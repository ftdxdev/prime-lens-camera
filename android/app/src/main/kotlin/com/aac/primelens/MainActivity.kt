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
        // 촬영 화면(volumeShutterEnabled): 업/다운 모두 셔터. 시스템 음량은 바꾸지 않는다.
        // 길게 눌러 반복(repeatCount>0)돼도 한 장만. 시트 열림 여부는 Dart 가 무시한다.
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
     * 셔터음: 합성 음원(CREDITS.md, tool/synth_shutter.py)을 저지연 SoundPool 로 재생.
     * 크기는 기본 카메라에 맞춘다. 재생 음원은 항상 assets/sounds/shutter_kr.wav
     * (피크 −6 dBFS). AOSP 기본 camera_click.ogg 와 50ms 창 RMS 가 같다
     * (비교 측정만 했고 AOSP 파일은 포함하지 않음). shutter.wav(−14 dBFS)는
     * 이전 "더 조용한" 버전이며 지금은 재생하지 않는다.
     *
     * - 강제 (Dart enforced, 또는 mustPlayShutterSound / canDisableShutterSound==false):
     *   벨소리·무음·진동 모두 FLAG_AUDIBILITY_ENFORCED 로 재생해 기본 카메라와
     *   같은 고정 크기를 쓴다. 강제 스트림이 없는 일부 기기는 알람 스트림으로 재시도.
     * - 그 외: 무음·진동이면 재생하지 않는다. 벨소리 모드면 같은 음원을
     *   USAGE_ASSISTANCE_SONIFICATION 으로 재생(기본 카메라처럼 효과음 음량).
     * - MediaActionSound 는 커스텀 음원이 아직 안 올랐을 때만 쓰고, 커스텀과
     *   겹쳐 두 번 나지 않게 한다. dBA 는 실기기 측정이 필요하다.
     */
    private var soundPool: SoundPool? = null
    private var enforcedPool: SoundPool? = null
    private var alarmPool: SoundPool? = null
    private var shutterId = 0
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
        // 기본 카메라와 같은 크기(−6 dBFS). 비강제 지역·벨소리 모드에서 쓴다.
        shutterId = normal.load(assetToCache("assets/sounds/shutter_kr.wav", "fc_shutter_kr.wav").absolutePath, 1)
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

    /** 기기가 셔터음을 강제하는지 (끄지 못하는지). API 33+ 는 mustPlayShutterSound, 그 전은 CameraInfo.canDisableShutterSound. */
    @Suppress("DEPRECATION")
    private fun deviceForcesShutterSound(): Boolean? {
        if (Build.VERSION.SDK_INT >= 33) return MediaActionSound.mustPlayShutterSound()
        return try {
            val n = android.hardware.Camera.getNumberOfCameras()
            var forced = false
            for (i in 0 until n) {
                val info = android.hardware.Camera.CameraInfo()
                android.hardware.Camera.getCameraInfo(i, info)
                if (!info.canDisableShutterSound) forced = true
            }
            forced
        } catch (_: Exception) {
            null
        }
    }

    private fun playShutter(dartEnforced: Boolean): Boolean {
        // 기기/지역이 강제하면 벨소리·무음과 관계없이 강제 스트림. 음량은 샘플 1.0.
        val enforced = dartEnforced || deviceForcesShutterSound() == true
        if (enforced) {
            loadEnforcedShutterSound()
            if (playLoaded(enforcedPool, enforcedId)) return true
            // 강제 스트림이 없거나 아직 안 오른 기기: 알람 스트림으로 무음에서도 냄.
            if (playLoaded(alarmPool, alarmId)) return true
            val sys = systemShutter ?: MediaActionSound().also { systemShutter = it }
            sys.play(MediaActionSound.SHUTTER_CLICK)
            return true
        }
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        // 강제 아닌 지역: 무음·진동에서는 소리 없음.
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return false
        if (playLoaded(soundPool, shutterId)) return true
        // 커스텀 음원이 아직 없으면 시스템 클릭 한 번만. 커스텀과 동시에 재생하지 않음.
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
