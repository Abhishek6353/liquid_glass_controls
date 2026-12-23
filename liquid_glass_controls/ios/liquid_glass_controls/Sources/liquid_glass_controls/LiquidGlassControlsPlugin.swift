import Flutter
import SwiftUI
import UIKit

public final class LiquidGlassControlsPlugin: NSObject, FlutterPlugin {
  private weak var registrar: FlutterPluginRegistrar?
  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger()
    let support = FlutterMethodChannel(name: "liquid_glass_controls", binaryMessenger: messenger)
    let plugin = LiquidGlassControlsPlugin()
    plugin.registrar=registrar
    registrar.addMethodCallDelegate(plugin,channel:support)
    if #available(iOS 26, *) {
      registrar.register(SwitchFactory(messenger), withId: "liquid_glass_controls/switch")
      registrar.register(GlassControlFactory(messenger), withId: "liquid_glass_controls/control")
    }
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    if #available(iOS 26,*), call.method == "alert", let p = call.arguments as? Properties {
      guard var parent=registrar?.viewController, parent.view.window != nil else {
        result(FlutterError(code:"unavailable",message:"Missing presenter",details:nil));return
      }
      while let next=parent.presentedViewController { parent=next }
      guard !(parent is UIAlertController), !parent.isBeingDismissed else {
        result(FlutterError(code:"busy",message:"Presentation in progress",details:nil)); return
      }
      let alert=UIAlertController(title:p.string("title"),message:p.string("message"),preferredStyle:.alert)
      alert.overrideUserInterfaceStyle=p.flag("dark") ? .dark:.light
      alert.addAction(UIAlertAction(title:p.string("cancel"),style:.cancel){_ in result(false)})
      alert.addAction(UIAlertAction(title:p.string("confirm"),style:p.flag("destructive") ? .destructive:.default){_ in result(true)})
      parent.present(alert,animated:true)
      return
    }
    guard call.method == "supportsGlass" else {
      result(FlutterMethodNotImplemented)
      return
    }
    if #available(iOS 26, *) { result(true) } else { result(false) }
  }
}

@available(iOS 26, *)
private final class SwitchFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(_ messenger: FlutterBinaryMessenger) { self.messenger = messenger }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    NativeSwitch(frame: frame, id: id, messenger: messenger, args: args)
  }
}

private struct Configuration {
  let value: Bool
  let enabled: Bool
  let label: String
  let rtl: Bool
  let dark: Bool
  let tint: Color?

  init(_ args: Any?) {
    let data = args as? [String: Any] ?? [:]
    value = data["value"] as? Bool ?? false
    enabled = data["enabled"] as? Bool ?? false
    label = data["label"] as? String ?? ""
    rtl = data["rtl"] as? Bool ?? false
    dark = data["dark"] as? Bool ?? false
    if let argb = (data["color"] as? NSNumber)?.uint32Value {
      tint = Color(
        .sRGB, red: Double((argb >> 16) & 255) / 255,
        green: Double((argb >> 8) & 255) / 255,
        blue: Double(argb & 255) / 255, opacity: Double(argb >> 24) / 255)
    } else {
      tint = nil
    }
  }
}

private final class SwitchModel: ObservableObject {
  @Published var config: Configuration
  @Published var value: Bool
  let channel: FlutterMethodChannel

  init(_ config: Configuration, channel: FlutterMethodChannel) {
    self.channel = channel
    self.config = config
    value = config.value
  }

  func setFromUser(_ next: Bool) {
    guard config.enabled, value != next else { return }
    value = next
    channel.invokeMethod("changed", arguments: next)
  }

  func update(_ next: Configuration) {
    config = next
    if value != next.value {
      withAnimation { value = next.value }
    }
  }
}

@available(iOS 26, *)
private struct SystemSwitch: View {
  @ObservedObject var model: SwitchModel

  var body: some View {
    Toggle(isOn: Binding(get: { model.value }, set: model.setFromUser)) {
      Text(verbatim: model.config.label)
    }
    .labelsHidden()
    .toggleStyle(.switch)
    // The label-free Toggle advertises 61 pt and draws a 63 pt track.
    .offset(x: model.config.rtl ? 1 : -1)
    .tint(model.config.tint)
    .disabled(!model.config.enabled)
    .environment(\.colorScheme, model.config.dark ? .dark : .light)
    .environment(\.layoutDirection, model.config.rtl ? .rightToLeft : .leftToRight)
  }
}

@available(iOS 26, *)
private final class NativeSwitch: NSObject, FlutterPlatformView {
  private let host: UIHostingController<SystemSwitch>
  private let channel: FlutterMethodChannel

  init(frame: CGRect, id: Int64, messenger: FlutterBinaryMessenger, args: Any?) {
    let channel = FlutterMethodChannel(
      name: "liquid_glass_controls/switch/\(id)", binaryMessenger: messenger)
    self.channel = channel
    let model = SwitchModel(Configuration(args), channel: channel)
    host = UIHostingController(rootView: SystemSwitch(model: model))
    super.init()
    host.view.frame = frame
    host.view.backgroundColor = .clear
    host.view.isOpaque = false
    host.view.clipsToBounds = false
    channel.setMethodCallHandler { [weak model] call, result in
      guard call.method == "update" else {
        result(FlutterMethodNotImplemented)
        return
      }
      model?.update(Configuration(call.arguments))
      result(nil)
    }
  }

  func view() -> UIView { host.view }
  deinit { channel.setMethodCallHandler(nil) }
}
