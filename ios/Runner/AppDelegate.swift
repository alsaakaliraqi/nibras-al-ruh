import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let heading = HeadingStreamHandler()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NibrasHeading") {
      let channel = FlutterEventChannel(name: "nibras/heading", binaryMessenger: registrar.messenger())
      channel.setStreamHandler(heading)
    }
  }
}

/// اتجاه الجهاز من الشمال الجغرافي مباشرة من iOS.
/// يشغّل تحديث الموقع حتى يكون trueHeading صالحاً، ويضبط اتجاه القراءة حسب تدوير الشاشة.
final class HeadingStreamHandler: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private var manager: CLLocationManager?
  private var sink: FlutterEventSink?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    guard CLLocationManager.headingAvailable() else {
      events(FlutterError(code: "NO_COMPASS", message: "Heading not available", details: nil))
      return nil
    }
    // ننشئ المدير هنا على الخيط الرئيسي حتى تصل التحديثات بشكل مضمون
    DispatchQueue.main.async {
      let m = CLLocationManager()
      m.delegate = self
      m.headingFilter = kCLHeadingFilterNone
      m.desiredAccuracy = kCLLocationAccuracyKilometer
      self.manager = m
      m.startUpdatingLocation()
      m.startUpdatingHeading()
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    manager?.stopUpdatingHeading()
    manager?.stopUpdatingLocation()
    manager?.delegate = nil
    manager = nil
    sink = nil
    return nil
  }

  /// يربط القراءة بأعلى الشاشة كما يراها المستخدم (عمودي أو عرضي)
  private func updateOrientation() {
    guard let manager = manager else { return }
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    switch scene?.interfaceOrientation {
    case .portraitUpsideDown: manager.headingOrientation = .portraitUpsideDown
    case .landscapeLeft: manager.headingOrientation = .landscapeRight
    case .landscapeRight: manager.headingOrientation = .landscapeLeft
    default: manager.headingOrientation = .portrait
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    updateOrientation()
    guard newHeading.headingAccuracy >= 0 else { return }
    let isTrue = newHeading.trueHeading >= 0
    let value = isTrue ? newHeading.trueHeading : newHeading.magneticHeading
    sink?([value, newHeading.headingAccuracy, isTrue ? 1.0 : 0.0])
  }

  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
    return true
  }
}
