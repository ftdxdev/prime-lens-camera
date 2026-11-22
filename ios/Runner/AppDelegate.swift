import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PrimeLensDevice") {
      PrimeLensDeviceChannel.register(messenger: registrar.messenger())
    }
  }
}

/// Prime Lens Camera 네이티브 채널 (iOS): 기기 식별자(iPhone19,2 등)와 렌즈별 가로 화각을 Dart 로 넘긴다.
/// 35mm 환산은 Dart(lib/core/calibration.dart, equivalentFromHorizontalFov)에서 계산한다.
/// 주의: 이 파일은 리눅스 박스에서 빌드/검증하지 못했다 (Xcode 필요).
enum PrimeLensShutter {
  static var player: AVAudioPlayer? = {
    let key = FlutterDartProject.lookupKey(forAsset: "assets/sounds/shutter.wav")
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else { return nil }
    try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
    let p = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
    p?.prepareToPlay()
    return p
  }()

  static func play() -> Bool {
    guard let p = player else { return false }
    p.currentTime = 0
    return p.play()
  }
}

enum PrimeLensDeviceChannel {
  static var channel: FlutterMethodChannel?

  static func register(messenger: FlutterBinaryMessenger) {
    let ch = FlutterMethodChannel(name: "com.aac.primelens/device", binaryMessenger: messenger)
    ch.setMethodCallHandler { call, result in
      switch call.method {
      case "getDeviceInfo":
        result([
          "platform": "ios",
          "model": machineIdentifier(),
          "manufacturer": "Apple",
          "system": UIDevice.current.systemVersion,
        ])
      case "playShutterSound":
        // 앱에 넣은 부드러운 합성 셔터음 (시스템 셔터음 1108 보다 작게). ambient = 무음 스위치 따름
        result(PrimeLensShutter.play())
      case "getCameraCharacteristics":
        result(readCameras())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    channel = ch
  }

  static func machineIdentifier() -> String {
    if let sim = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
      return sim
    }
    var info = utsname()
    uname(&info)
    let mirror = Mirror(reflecting: info.machine)
    return mirror.children.reduce(into: "") { acc, el in
      guard let v = el.value as? Int8, v != 0 else { return }
      acc.append(Character(UnicodeScalar(UInt8(v))))
    }
  }

  static func readCameras() -> [[String: Any]] {
    let types: [AVCaptureDevice.DeviceType] = [
      .builtInWideAngleCamera, .builtInUltraWideCamera, .builtInTelephotoCamera,
    ]
    let session = AVCaptureDevice.DiscoverySession(
      deviceTypes: types, mediaType: .video, position: .back)
    var out: [[String: Any]] = []
    // 광각을 먼저 (Dart 쪽은 첫 후면 카메라를 기준 광각으로 본다)
    let devices = session.devices.sorted { a, b in
      (a.deviceType == .builtInWideAngleCamera ? 0 : 1) < (b.deviceType == .builtInWideAngleCamera ? 0 : 1)
    }
    for d in devices {
      let kind: String
      switch d.deviceType {
      case .builtInUltraWideCamera: kind = "ultraWide"
      case .builtInTelephotoCamera: kind = "tele"
      default: kind = "wide"
      }
      var m: [String: Any] = [
        "id": d.uniqueID,
        "facing": "back",
        "kind": kind,
        "zoomMin": Double(d.minAvailableVideoZoomFactor),
        "zoomMax": Double(d.maxAvailableVideoZoomFactor),
      ]
      if let fov = fourByThreeFov(d) {
        m["hfov"] = Double(fov)
      }
      out.append(m)
    }
    return out
  }

  /// 4:3 포맷 중 가장 큰 해상도의 가로 화각 (사진 촬영 기준).
  static func fourByThreeFov(_ d: AVCaptureDevice) -> Float? {
    var best: (Int32, Float)?
    for f in d.formats {
      let dim = CMVideoFormatDescriptionGetDimensions(f.formatDescription)
      guard dim.height > 0 else { continue }
      let ratio = Double(dim.width) / Double(dim.height)
      if abs(ratio - 4.0 / 3.0) < 0.02 {
        if best == nil || dim.width > best!.0 {
          best = (dim.width, f.videoFieldOfView)
        }
      }
    }
    return best?.1 ?? d.activeFormat.videoFieldOfView
  }
}
