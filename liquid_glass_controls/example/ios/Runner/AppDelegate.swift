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
    // UIKit may present a context menu outside the control's view hierarchy.
    // Only the example app changes its window when the user switches themes.
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "GalleryAppearance")
    else { return }
    let appearance = FlutterMethodChannel(
      name: "liquid_glass_controls_example/appearance", binaryMessenger: registrar.messenger())
    appearance.setMethodCallHandler { [weak registrar] call, result in
      guard call.method == "setDark", let dark = call.arguments as? Bool else {
        return result(FlutterMethodNotImplemented)
      }
      registrar?.viewController?.viewIfLoaded?.window?.overrideUserInterfaceStyle =
        dark ? .dark : .light
      result(nil)
    }
  }
}
