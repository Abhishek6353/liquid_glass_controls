import SwiftUI

@available(iOS 26, *)
extension ControlView {
  // A full TabView installs a page background. This standalone bar lets
  // Flutter own the pages and lets the glass sample the Flutter backdrop.
  var floatingTabs: some View {
    HStack(spacing: 0) {
      ForEach(Array(model.items.enumerated()), id: \.offset) { i, item in
        let active = i == model.selection
        Button {
          if active {
            model.emit("reselect", i)
          } else {
            withAnimation(p.flag("motion") ? .snappy(duration: 0.25) : nil) { model.choose(i) }
          }
        } label: {
          VStack(spacing: 3) {
            Image(systemName: item.string("symbol")).font(.system(size: 20))
            Text(verbatim: item.string("label")).font(.caption2.weight(.semibold)).lineLimit(1)
          }.foregroundStyle(active ? (tint ?? .accentColor) : .primary)
            .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Capsule())
            .background {
              if active {
                Capsule().fill(.primary.opacity(0.09)).matchedGeometryEffect(
                  id: "selected", in: groupID)
              }
            }
        }.buttonStyle(.plain).accessibilityLabel(item.string("label"))
          .accessibilityAddTraits(active ? .isSelected : [])
      }
    }.padding(5).glassEffect(.regular.interactive())
  }

  var toolbar: some View {
    HStack(spacing: 0) {
      ForEach(Array(model.items.enumerated()), id: \.offset) { i, item in
        Button {
          model.emit("activate", i)
        } label: {
          Image(systemName: item.string("symbol")).font(.system(size: 19))
            .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(!item.flag("enabled"))
          .accessibilityLabel(item.string("label"))
          .foregroundStyle(item.flag("destructive") ? Color.red : Color.primary)
      }
    }.glassEffect(.regular.interactive())
  }

  var picker: some View {
    let selection = Binding(get: { model.selection }, set: { model.choose($0) })
    let picker = Picker(p.string("label"), selection: selection) {
      ForEach(Array(model.items.enumerated()), id: \.offset) { i, item in
        Text(verbatim: item.string("label")).tag(i).disabled(!item.flag("enabled"))
      }
    }.labelsHidden().disabled(!p.flag("enabled"))
    return Group {
      if p.string("kind") == "segments" {
        picker.pickerStyle(.segmented)
      } else {
        picker.pickerStyle(.menu).padding(.horizontal, 8).frame(minHeight: 44).glassEffect(.regular.interactive())
      }
    }.tint(tint)
  }
}

@available(iOS 26, *)
struct EditableField: View {
  @ObservedObject var model: ControlState
  @FocusState private var editing: Bool
  var search: Bool { model.data.string("kind") == "search" }
  var body: some View {
    let binding = Binding(
      get: { model.text },
      set: { v in
        if v != model.text {
          model.text = v
          model.emit("edit", v)
        }
      })
    HStack(spacing: 8) {
      HStack(spacing: 6) {
        if search { Image(systemName: "magnifyingglass").foregroundStyle(.secondary) }
        TextField(model.data.string("placeholder"), text: binding)
          .textFieldStyle(.plain).focused($editing)
          .submitLabel(search ? .search : .done)
          .onSubmit { model.emit("submit", model.text) }
        if editing && !model.text.isEmpty {
          Button {
            binding.wrappedValue = ""
          } label: {
            Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
          }
          .buttonStyle(.plain).accessibilityLabel("Clear")
        }
      }.padding(.horizontal, 16).frame(maxHeight: .infinity).glassEffect(.regular.interactive())
      if search && editing {
        Button("Cancel") {
          editing = false
          binding.wrappedValue = ""
          model.emit("cancel")
        }.buttonStyle(.plain).foregroundStyle(Color.accentColor).fixedSize()
      }
    }.disabled(!model.data.flag("enabled"))
  }
}

@available(iOS 26, *)
struct PresentationControl: View {
  @ObservedObject var model: ControlState
  @State private var presented = false
  @State private var picked: Int?
  var p: Properties { model.data }
  var kind: String { p.string("kind") }
  var label: some View { Text(verbatim: p.string("label")).lineLimit(1).frame(maxWidth: .infinity) }
  var trigger: some View {
    Button {
      picked = nil
      presented = true
    } label: {
      label
    }.buttonStyle(.glass).controlSize(.large)
  }
  @ViewBuilder var choices: some View {
    ForEach(Array(model.items.enumerated()), id: \.offset) { i, item in
      Button(role: item.flag("destructive") ? .destructive : nil) {
        if kind == "sheet" || kind == "popover" {
          picked = i
          presented = false
        } else {
          model.emit("activate", i)
        }
      } label: {
        if item.string("symbol").isEmpty {
          Text(verbatim: item.string("label"))
        } else {
          Label(item.string("label"), systemImage: item.string("symbol"))
        }
      }.disabled(!item.flag("enabled"))
    }
  }
  var details: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Text(verbatim: p.string("title")).font(.title2.bold())
        Text(verbatim: p.string("message")).foregroundStyle(.secondary)
        choices.buttonStyle(.glass)
      }.frame(maxWidth: .infinity, alignment: .leading).padding(24)
    }
  }
  func finish() {
    if let i = picked { model.emit("activate", i) }
    model.emit("dismiss")
    picked = nil
  }
  @ViewBuilder var body: some View {
    switch kind {
    case "menu":
      Menu {
        choices
      } label: {
        label
      }.buttonStyle(.glass).controlSize(.large).disabled(model.items.isEmpty)
    case "context":
      label.padding(.vertical, 13).glassEffect(.regular.interactive()).contextMenu { choices }
    case "popover":
      trigger.popover(isPresented: $presented) {
        details.frame(width: 290, height: 246).presentationCompactAdaptation(.popover)
          .onDisappear { finish() }
      }
    case "sheet":
      trigger.sheet(isPresented: $presented, onDismiss: finish) {
        details.presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
      }
    default: EmptyView()
    }
  }
}
