import Flutter
import Localytics
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let appKey = Self.localyticsAppKey

    let builder = Localytics.builder()
      .settingAppKey(appKey)
      .settingLaunchOptions(launchOptions)

    #if DEBUG
    builder.settingLoggingEnabled(true)
    #endif

    builder.build().autoIntegrate()

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// Reads the iOS Localytics app key injected from `.env` via
  /// `ios/Flutter/LocalyticsEnv.xcconfig` → `Info.plist`. Falls back to a
  /// safe placeholder so an unconfigured tree still launches and surfaces
  /// the missing-key state in the sample UI.
  private static var localyticsAppKey: String {
    guard let raw = Bundle.main.object(forInfoDictionaryKey: "LocalyticsAppKey") as? String else {
      return "YOUR_IOS_APP_KEY"
    }
    let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if key.isEmpty || key.contains("$(") {
      return "YOUR_IOS_APP_KEY"
    }
    return key
  }
}
