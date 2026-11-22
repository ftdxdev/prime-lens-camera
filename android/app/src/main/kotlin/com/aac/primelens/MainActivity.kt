package com.aac.primelens

import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.FlutterInjector
import java.io.File
import android.view.KeyEvent
import android.os.Build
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
     * 셔터음: 앱에 넣은 부드러운 합성 음원(assets/sounds/shutter.wav, 직접 합성 → CREDITS.md)을
     * 저지연 SoundPool 로 시스템 효과음(sonification) 스트림에 재생한다.
     * MediaActionSound 는 시스템 강제 음량이라 기본 카메라보다 크게 들려서 교체 (v0.4.0).
     */
    private var soundPool: SoundPool? = null
    private var shutterId = 0
    private var shutterReady = false

    private fun loadShutterSound() {
        if (soundPool != null) return
        val pool = SoundPool.Builder()
            .setMaxStreams(2)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
        pool.setOnLoadCompleteListener { _, _, status -> shutterReady = status == 0 }
        soundPool = pool
        // flutter_assets 는 압축될 수 있어 openFd 대신 캐시 파일로 복사해 로드
        val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset("assets/sounds/shutter.wav")
        val out = File(cacheDir, "fc_shutter.wav")
        assets.open(key).use { input -> out.outputStream().use { input.copyTo(it) } }
        shutterId = pool.load(out.absolutePath, 1)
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
                    try {
                        val pool = soundPool
                        if (pool != null && shutterReady) {
                            // 음원 자체를 기본 셔터음보다 약 8dB 작게 만들었으므로 볼륨은 1.0
                            pool.play(shutterId, 1f, 1f, 1, 0, 1f)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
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
        try { soundPool?.release(); soundPool = null } catch (_: Exception) {}
        super.onDestroy()
    }
}
