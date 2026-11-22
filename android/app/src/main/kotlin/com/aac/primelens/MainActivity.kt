package com.aac.primelens

import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaActionSound
import android.media.SoundPool
import io.flutter.FlutterInjector
import java.io.File
import android.view.KeyEvent
import android.os.Build
import android.telephony.TelephonyManager
import java.util.TimeZone
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * 포칼캠 네이티브 채널: 기기 모델 코드와 Camera2 렌즈 특성(초점거리·센서 크기)을 Dart 로 넘긴다.
 * 35mm 환산 계산은 테스트하기 쉽도록 Dart(lib/core/calibration.dart)에서 한다.
 */
class MainActivity : FlutterActivity() {
    private var volumeChannel: MethodChannel? = null
    private var volumeShutterEnabled = false
    private val capturedKeys = mutableSetOf<Int>()

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val key = event.keyCode
        if (key == KeyEvent.KEYCODE_VOLUME_UP || key == KeyEvent.KEYCODE_VOLUME_DOWN) {
            when (event.action) {
                KeyEvent.ACTION_DOWN -> {
                    if (event.repeatCount == 0 && volumeShutterEnabled && hasWindowFocus()) {
                        capturedKeys.add(key)
                        volumeChannel?.invokeMethod("shutter", null)
                        return true
                    }
                    if (key in capturedKeys) return true
                }
                KeyEvent.ACTION_UP -> if (capturedKeys.remove(key)) return true
            }
        }
        return super.dispatchKeyEvent(event)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus) capturedKeys.clear()
    }

    private val channel = "com.aac.primelens/device"

    /**
     * 셔터음: 앱에 넣은 부드러운 합성 음원(직접 합성 → CREDITS.md, tool/synth_shutter.py)을 저지연 SoundPool 로 재생.
     *
     * - 한국 밖 (enforced=false): assets/sounds/shutter.wav (AOSP 기본음보다 약 8dB 작게) 를
     *   시스템 효과음(USAGE_ASSISTANCE_SONIFICATION) 스트림으로 → 시스템 음량·무음·진동 모드를 따른다.
     * - 한국 (enforced=true, TTA 표준 TTAK.KO-06.0063/R2: 무음 모드에서도 60~68 dBA):
     *   assets/sounds/shutter_kr.wav (+8dB, AOSP 기본 셔터음과 같은 크기) 를
     *   1) 벨소리 모드: 일반 효과음 스트림(USAGE_ASSISTANCE_SONIFICATION) — 시스템 음량을 따름.
     *      (예전엔 벨소리에서도 FLAG_AUDIBILITY_ENFORCED 를 써서 음량이 고정·과하게 들릴 수 있었음)
     *   2) 무음·진동 + 기기가 셔터음을 강제하면(국내 출시폰, API 33+ mustPlayShutterSound)
     *      FLAG_AUDIBILITY_ENFORCED (= STREAM_SYSTEM_ENFORCED)
     *   3) 무음·진동 + 강제 아님(해외 구매폰 등) 알람(USAGE_ALARM) 스트림 → 무음 모드에서도 울림.
     *      이때 크기는 사용자의 알람 음량을 따른다 (앱이 사용자 음량 설정을 바꾸지는 않음).
     *   시스템 MediaActionSound 는 커스텀 음원이 아직 안 올랐을 때만 쓴다. 커스텀과 겹쳐 두 번
     *   나지 않게, 풀이 준비되면 시스템 클릭은 재생하지 않는다.
     *   dBA 는 기기·케이스마다 달라 앱이 잴 수 없다 → 실기기 측정 필요 (WORKLOG).
     */
    private var soundPool: SoundPool? = null
    private var enforcedPool: SoundPool? = null
    private var alarmPool: SoundPool? = null
    private var shutterId = 0
    private var sonificationKrId = 0
    private var enforcedId = 0
    private var alarmId = 0
    private val readyIds = mutableSetOf<Int>()
    private var systemShutter: MediaActionSound? = null

    private fun assetToCache(asset: String, name: String): File {
        // flutter_assets 는 압축될 수 있어 openFd 대신 캐시 파일로 복사해 로드
        val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
        val out = File(cacheDir, name)
        assets.open(key).use { input -> out.outputStream().use { input.copyTo(it) } }
        return out
    }

    private fun makePool(attrs: AudioAttributes): SoundPool {
        val pool = SoundPool.Builder().setMaxStreams(2).setAudioAttributes(attrs).build()
        pool.setOnLoadCompleteListener { _, id, status ->
            if (status == 0) synchronized(readyIds) { readyIds.add(id) }
        }
        return pool
    }

    private fun isReady(id: Int): Boolean = id != 0 && synchronized(readyIds) { id in readyIds }

    private fun playLoaded(pool: SoundPool?, id: Int): Boolean {
        if (pool == null || !isReady(id)) return false
        pool.play(id, 1f, 1f, 1, 0, 1f)
        return true
    }

    private fun loadShutterSound() {
        if (soundPool != null) return
        val normal = makePool(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        soundPool = normal
        shutterId = normal.load(assetToCache("assets/sounds/shutter.wav", "fc_shutter.wav").absolutePath, 1)
        // 한국·벨소리 모드: 같은 효과음 스트림으로 kr 음원(음량은 시스템 따름)
        sonificationKrId = normal.load(assetToCache("assets/sounds/shutter_kr.wav", "fc_shutter_kr.wav").absolutePath, 1)
    }

    /** 한국용 강제·알람 풀. 엔진 시작 때와 prepareShutter 에서 호출. */
    private fun loadEnforcedShutterSound() {
        if (enforcedPool != null) return
        val kr = assetToCache("assets/sounds/shutter_kr.wav", "fc_shutter_kr.wav").absolutePath
        val enforced = makePool(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .setFlags(AudioAttributes.FLAG_AUDIBILITY_ENFORCED)
                .build()
        )
        val alarm = makePool(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        enforcedPool = enforced
        alarmPool = alarm
        enforcedId = enforced.load(kr, 1)
        alarmId = alarm.load(kr, 1)
    }

    /** 기기가 셔터음을 강제하는지 (API 33+ 만 알 수 있음, 그 전은 null = 모름). */
    private fun deviceForcesShutterSound(): Boolean? =
        if (Build.VERSION.SDK_INT >= 33) MediaActionSound.mustPlayShutterSound() else null

    private fun playShutter(enforced: Boolean): Boolean {
        if (!enforced) {
            // 음원 자체를 기본 셔터음보다 약 8dB 작게 만들었으므로 볼륨은 1.0
            return playLoaded(soundPool, shutterId)
        }
        loadEnforcedShutterSound()
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val ringerNormal = audio.ringerMode == AudioManager.RINGER_MODE_NORMAL
        // 벨소리 모드에서는 강제 스트림을 쓰지 않는다 (음량 고정·과대 출력 방지).
        // 무음·진동에서만 강제/알람 스트림으로 TTA 를 맞춘다.
        val (pool, id) = when {
            ringerNormal -> soundPool to sonificationKrId
            deviceForcesShutterSound() == true -> enforcedPool to enforcedId
            else -> alarmPool to alarmId
        }
        if (playLoaded(pool, id)) return true
        // 커스텀 음원이 아직 없으면(첫 수 ms) 시스템 클릭으로 한 번만. 커스텀과 동시에 재생하지 않음.
        val sys = systemShutter ?: MediaActionSound().also { systemShutter = it }
        sys.play(MediaActionSound.SHUTTER_CLICK)
        return true
    }

    private fun regionHints(): Map<String, Any?> {
        val tm = try {
            getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        } catch (_: Exception) { null }
        val sim = try { tm?.simCountryIso } catch (_: Exception) { null }
        // CDMA 망에서는 networkCountryIso 가 부정확할 수 있다 → Dart 는 SIM 을 먼저 본다
        val net = try { tm?.networkCountryIso } catch (_: Exception) { null }
        val locale = resources.configuration.locales.get(0)
        return mapOf(
            "simCountry" to sim,
            "networkCountry" to net,
            "timeZone" to TimeZone.getDefault().id,
            "localeRegion" to locale?.country,
            "deviceForcesShutter" to deviceForcesShutterSound(),
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        volumeChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.aac.primelens/volume").also {
            it.setMethodCallHandler { call, result ->
                if (call.method == "enable") {
                    volumeShutterEnabled = call.arguments == true
                    result.success(null)
                } else result.notImplemented()
            }
        }
        try { loadShutterSound() } catch (_: Exception) {}
        // 한국 첫 촬영에서 풀 미준비 → 시스템 클릭이 섞이지 않게 미리 올린다.
        try { loadEnforcedShutterSound() } catch (_: Exception) {}
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceInfo" -> result.success(
                    mapOf(
                        "platform" to "android",
                        "model" to Build.MODEL,
                        "manufacturer" to Build.MANUFACTURER,
                        "device" to Build.DEVICE,
                        "sdk" to Build.VERSION.SDK_INT,
                    )
                )
                "getCameraCharacteristics" -> {
                    try {
                        result.success(readCameras())
                    } catch (e: Exception) {
                        result.error("camera_chars", e.message, null)
                    }
                }
                "playShutterSound" -> {
                    val enforced = call.argument<Boolean>("enforced") == true
                    try {
                        result.success(playShutter(enforced))
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "prepareShutter" -> {
                    if (call.argument<Boolean>("enforced") == true) {
                        try { loadEnforcedShutterSound() } catch (_: Exception) {}
                    }
                    result.success(null)
                }
                "getRegionHints" -> result.success(regionHints())
                else -> result.notImplemented()
            }
        }
    }

    private fun readCameras(): List<Map<String, Any?>> {
        val mgr = getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val out = mutableListOf<Map<String, Any?>>()
        for (id in mgr.cameraIdList) {
            try {
                out.add(describe(mgr, id, includePhysicals = true))
            } catch (_: Exception) {
                // 일부 기기는 특정 ID 조회 시 예외 → 건너뜀
            }
        }
        return out
    }

    private fun describe(mgr: CameraManager, id: String, includePhysicals: Boolean): Map<String, Any?> {
        val c = mgr.getCameraCharacteristics(id)
        val facing = when (c.get(CameraCharacteristics.LENS_FACING)) {
            CameraMetadata.LENS_FACING_BACK -> "back"
            CameraMetadata.LENS_FACING_FRONT -> "front"
            else -> "external"
        }
        val focal = c.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)?.map { it.toDouble() } ?: emptyList()
        val size = c.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE)
        val pixel = c.get(CameraCharacteristics.SENSOR_INFO_PIXEL_ARRAY_SIZE)
        val active = c.get(CameraCharacteristics.SENSOR_INFO_ACTIVE_ARRAY_SIZE)
        val caps = c.get(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES)?.toList() ?: emptyList()
        val logical = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
            caps.contains(CameraMetadata.REQUEST_AVAILABLE_CAPABILITIES_LOGICAL_MULTI_CAMERA)

        val m = mutableMapOf<String, Any?>(
            "id" to id,
            "facing" to facing,
            "focalLengths" to focal,
            "sensorW" to size?.width?.toDouble(),
            "sensorH" to size?.height?.toDouble(),
            "pixelW" to pixel?.width,
            "pixelH" to pixel?.height,
            "activeW" to active?.width(),
            "activeH" to active?.height(),
            "logical" to logical,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            c.get(CameraCharacteristics.CONTROL_ZOOM_RATIO_RANGE)?.let {
                m["zoomMin"] = it.lower.toDouble()
                m["zoomMax"] = it.upper.toDouble()
            }
        }
        if (includePhysicals && logical && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val phys = mutableListOf<Map<String, Any?>>()
            for (pid in c.physicalCameraIds) {
                try {
                    phys.add(describe(mgr, pid, includePhysicals = false))
                } catch (_: Exception) {
                }
            }
            m["physicals"] = phys
        }
        return m
    }

    override fun onDestroy() {
        for (p in listOf(soundPool, enforcedPool, alarmPool)) {
            try { p?.release() } catch (_: Exception) {}
        }
        soundPool = null; enforcedPool = null; alarmPool = null
        try { systemShutter?.release() } catch (_: Exception) {}
        systemShutter = null
        super.onDestroy()
    }
}
