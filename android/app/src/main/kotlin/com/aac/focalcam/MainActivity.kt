package com.aac.focalcam

import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.media.MediaActionSound
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * 포칼캠 네이티브 채널: 기기 모델 코드와 Camera2 렌즈 특성(초점거리·센서 크기)을 Dart 로 넘긴다.
 * 35mm 환산 계산은 테스트하기 쉽도록 Dart(lib/core/calibration.dart)에서 한다.
 */
class MainActivity : FlutterActivity() {
    private val channel = "com.aac.focalcam/device"

    /** 시스템 셔터음 (음원 라이선스 문제 없음). 앱 시작 시 미리 로드. */
    private val shutterSound: MediaActionSound by lazy {
        MediaActionSound().apply { load(MediaActionSound.SHUTTER_CLICK) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        try { shutterSound } catch (_: Exception) {}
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
                        shutterSound.play(MediaActionSound.SHUTTER_CLICK)
                        result.success(true)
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
        try { shutterSound.release() } catch (_: Exception) {}
        super.onDestroy()
    }
}
