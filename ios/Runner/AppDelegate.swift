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

/// 셔터음. 재생 음원은 기본 카메라와 같은 크기의 shutter_kr.wav (−6 dBFS, AOSP 와 RMS 동일).
/// - 비강제: 세션 `.ambient` → 무음 스위치가 켜져 있으면 소리가 안 난다.
/// - 강제(한국·일본 등): 세션 `.playback` → 무음 스위치를 무시한다.
///   iOS 는 FLAG_AUDIBILITY_ENFORCED 가 없어 크기가 기기 음량을 따를 수 있다 (한계).
///   `.mixWithOthers` 로 다른 앱의 음악은 끊지 않는다.
enum PrimeLensShutter {
  /// nil = 아직 세션 카테고리를 정하지 않음 (첫 재생·prepare 때 설정).
  static var enforced: Bool?

  static func makePlayer(_ asset: String) -> AVAudioPlayer? {
    let key = FlutterDartProject.lookupKey(forAsset: asset)
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else { return nil }
    let p = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
    p?.prepareToPlay()
    return p
  }

  static var player: AVAudioPlayer? = makePlayer("assets/sounds/shutter.wav")
  static var krPlayer: AVAudioPlayer? = makePlayer("assets/sounds/shutter_kr.wav")

  static func setEnforced(_ on: Bool) {
    enforced = on
    let category: AVAudioSession.Category = on ? .playback : .ambient
    try? AVAudioSession.sharedInstance().setCategory(category, options: [.mixWithOthers])
  }

  static func play(enforced requested: Bool) -> Bool {
    if requested != enforced { setEnforced(requested) }
    // 기본 카메라와 같은 크기. 이전의 더 작은 shutter.wav 는 쓰지 않는다.
    guard let p = krPlayer ?? player else { return false }
    p.currentTime = 0
    p.volume = 1
    return p.play()
  }

  static func regionHints() -> [String: Any] {
    // iOS 16+ 는 CTCarrier 가 폐기되어 SIM/망 국가를 알 수 없다 → 시간대·지역 설정만 넘긴다.
    var region: String?
    if #available(iOS 16, *) {
      region = Locale.current.region?.identifier
    } else {
      region = Locale.current.regionCode
    }
    var m: [String: Any] = ["timeZone": TimeZone.current.identifier]
    if let r = region { m["localeRegion"] = r }
    return m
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
        // 한국 밖: 부드러운 합성 셔터음, ambient(무음 스위치 따름). 한국: playback(무음 스위치 무시)
        let args = call.arguments as? [String: Any]
        result(PrimeLensShutter.play(enforced: (args?["enforced"] as? Bool) ?? false))
      case "prepareShutter":
        let args = call.arguments as? [String: Any]
        PrimeLensShutter.setEnforced((args?["enforced"] as? Bool) ?? false)
        result(nil)
      case "getRegionHints":
        result(PrimeLensShutter.regionHints())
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
