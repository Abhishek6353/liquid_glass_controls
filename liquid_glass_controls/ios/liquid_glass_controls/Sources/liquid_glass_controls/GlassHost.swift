import Flutter
import SwiftUI
import UIKit

typealias Properties = [String: Any]

extension Dictionary where Key == String, Value == Any {
  func string(_ key: String) -> String { self[key] as? String ?? "" }
  func flag(_ key: String) -> Bool { self[key] as? Bool ?? false }
  func number(_ key: String, _ defaultValue: Double = 0) -> Double {
    (self[key] as? NSNumber)?.doubleValue ?? defaultValue
  }
  func color(_ key: String) -> Color? {
    guard let bits = (self[key] as? NSNumber)?.uint32Value else { return nil }
    return Color(
      .sRGB, red: Double((bits >> 16) & 255) / 255, green: Double((bits >> 8) & 255) / 255,
      blue: Double(bits & 255) / 255, opacity: Double(bits >> 24) / 255)
  }
}

@available(iOS 26, *)
final class GlassControlFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(_ messenger: FlutterBinaryMessenger) { self.messenger = messenger }
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
  func create(withFrame frame: CGRect, viewIdentifier id: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    GlassHost(frame: frame, id: id, messenger: messenger, data: args as? Properties ?? [:])
  }
}

@available(iOS 26, *)
final class ControlState: ObservableObject {
  @Published var data: Properties
  @Published var progress: Double
  @Published var selection: Int
  @Published var text: String
  let channel: FlutterMethodChannel
  init(_ properties: Properties, channel: FlutterMethodChannel) {
    data = properties
    progress = properties.number("value")
    selection = Int(properties.number("value"))
    text = properties.string("text")
    self.channel = channel
  }
  func update(_ next: Properties) {
    data = next
    if next.string("kind") == "slider" {
      let v = next.number("value")
      if progress != v { progress = v }
    }
    if next["value"] is Int {
      let v = Int(next.number("value"))
      if selection != v { selection = v }
    }
    if next.string("text") != text { text = next.string("text") }
  }
  func emit(_ event: String, _ value: Any? = nil) {
    channel.invokeMethod(event, arguments: value)
  }
  func choose(_ index: Int) {
    guard index != selection else { return }
    selection = index
    emit("select", index)
  }
  var items: [Properties] { data["items"] as? [Properties] ?? [] }
}

// Attach the hosting controller to the view hierarchy for sheets, menus and focus.
@available(iOS 26, *)
private final class ControlRoot: UIView {
  let host: UIHostingController<ControlView>
  init(frame: CGRect, model: ControlState) {
    host = UIHostingController(rootView: ControlView(model: model))
    super.init(frame: frame)
    applyAppearance(model.data)
    backgroundColor = .clear
    host.view.backgroundColor = .clear
    host.view.isOpaque = false
    host.safeAreaRegions = []
    host.view.frame = bounds
    host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addSubview(host.view)
    if model.data.string("kind") == "surface" {
      isUserInteractionEnabled = false
      accessibilityElementsHidden = true
    }
  }
  required init?(coder: NSCoder) { nil }
  // Context menus use UIKit's trait collection outside the SwiftUI tree.
  func applyAppearance(_ properties: Properties) {
    let style: UIUserInterfaceStyle = properties.flag("dark") ? .dark : .light
    if overrideUserInterfaceStyle != style {
      overrideUserInterfaceStyle = style
      host.overrideUserInterfaceStyle = style
    }
  }
  override func didMoveToWindow() {
    super.didMoveToWindow()
    guard window != nil else {
      if host.parent != nil {
        host.willMove(toParent: nil)
        host.removeFromParent()
      }
      return
    }
    var candidate: UIResponder? = next
    while let responder = candidate {
      if let controller = responder as? UIViewController {
        if host.parent == nil {
          controller.addChild(host)
          host.didMove(toParent: controller)
        }
        break
      }
      candidate = responder.next
    }
  }
}

@available(iOS 26, *)
private final class GlassHost: NSObject, FlutterPlatformView {
  let container: ControlRoot
  let state: ControlState
  init(frame: CGRect, id: Int64, messenger: FlutterBinaryMessenger, data: Properties) {
    let channel = FlutterMethodChannel(
      name: "liquid_glass_controls/control/\(id)", binaryMessenger: messenger)
    let model = ControlState(data, channel: channel)
    state = model
    container = ControlRoot(frame: frame, model: model)
    super.init()
    channel.setMethodCallHandler { [weak model, weak container] call, result in
      guard call.method == "update", let next = call.arguments as? Properties else {
        result(FlutterMethodNotImplemented)
        return
      }
      container?.applyAppearance(next)
      model?.update(next)
      result(nil)
    }
  }
  func view() -> UIView { container }
  deinit { state.channel.setMethodCallHandler(nil) }
}
