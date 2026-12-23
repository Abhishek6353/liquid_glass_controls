import SwiftUI

@available(iOS 26, *)
struct ControlView: View {
  @ObservedObject var model: ControlState
  @Namespace var groupID
  var p: Properties { model.data }
  var tint: Color? { p.color("tint") ?? p.color("accent") }

  var body: some View {
    control
      .environment(\.colorScheme, p.flag("dark") ? .dark : .light)
      .environment(\.layoutDirection, p.flag("rtl") ? .rightToLeft : .leftToRight)
  }

  @ViewBuilder var control: some View {
    switch p.string("kind") {
    case "surface":
      let glass: Glass = p.flag("clear") ? .clear : .regular
      Color.clear.glassEffect(
        glass.tint(p.color("tint")), in: RoundedRectangle(cornerRadius: p.number("radius"))
      )
      .accessibilityHidden(true)
    case "button":
      let button = Button {
        model.emit("activate")
      } label: {
        Text(verbatim: p.string("label")).lineLimit(1).frame(maxWidth: .infinity)
      }.controlSize(.large).disabled(!p.flag("enabled"))
      if p.flag("prominent") {
        button.buttonStyle(.glassProminent).tint(tint)
      } else {
        button.buttonStyle(.glass).tint(p.color("tint"))
      }
    case "icon":
      Button {
        model.emit("activate")
      } label: {
        Image(systemName: p.string("symbol")).font(.system(size: 19, weight: .medium))
      }.buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
        .accessibilityLabel(p.string("label")).disabled(!p.flag("enabled")).tint(p.color("tint"))
    case "group": group
    case "slider": slider
    case "tabs": floatingTabs
    case "toolbar": toolbar
    case "picker", "segments": picker
    case "search", "field": EditableField(model: model)
    case "menu", "context", "popover", "sheet": PresentationControl(model: model)
    default: EmptyView()
    }
  }

  var group: some View {
    GlassEffectContainer(spacing: p.number("spacing") + 10) {
      HStack(spacing: p.number("spacing")) {
        ForEach(Array(model.items.enumerated()), id: \.offset) { i, item in
          if i == 0 || p.flag("expanded") {
            Button {
              model.emit("activate", i)
            } label: {
              Image(systemName: item.string("symbol")).font(.system(size: 19))
                .frame(width: 48, height: 48).contentShape(Circle())
            }.buttonStyle(.plain).disabled(!item.flag("enabled"))
              .accessibilityLabel(item.string("label"))
              .glassEffect(.regular.interactive(), in: .circle)
              .glassEffectID(i, in: groupID)
          }
        }
      }
    }.frame(maxWidth: .infinity, alignment: .leading)
      .animation(p.flag("motion") ? .snappy(duration: 0.34) : nil, value: p.flag("expanded"))
  }

  var slider: some View {
    let low = p.number("min")
    let high = p.number("max", 1)
    let binding = Binding(
      get: { model.progress },
      set: { v in
        guard model.progress != v else { return }
        model.progress = v
        model.emit("change", v)
      })
    let editing: (Bool) -> Void = { active in model.emit(active ? "begin" : "end", model.progress) }
    return Group {
      if p.number("divisions") > 0 {
        Slider(
          value: binding, in: low...high, step: (high - low) / p.number("divisions"),
          onEditingChanged: editing)
      } else {
        Slider(value: binding, in: low...high, onEditingChanged: editing)
      }
    }.accessibilityLabel(p.string("label")).disabled(!p.flag("enabled")).tint(tint)
  }

}
