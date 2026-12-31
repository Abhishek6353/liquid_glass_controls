import SwiftUI

@main
struct ReferenceApp: App {
  var body: some Scene {
    WindowGroup { ReferenceGallery() }
  }
}

struct ReferenceGallery: View {
  @State private var selection = 0
  @State private var dark = false
  @State private var mode = 0
  var body: some View {
    TabView(selection: $selection) {
      Tab("Showcase", systemImage: "square.stack.3d.up.fill", value: 0) { MotionReference() }
      Tab("Controls", systemImage: "slider.horizontal.3", value: 1) { ControlsReference() }
      Tab("Overlays", systemImage: "rectangle.on.rectangle", value: 2) { OverlaysReference() }
    }.overlay(alignment: .top) {
      HStack(spacing: 10) {
        Picker("Renderer", selection: $mode) {
          Text("Auto").tag(0)
          Text("Shader").tag(1)
          Text("Blur").tag(2)
        }.pickerStyle(.segmented).padding(5).frame(height: 48).glassEffect()
        Button {
          dark.toggle()
        } label: {
          Image(systemName: dark ? "sun.max.fill" : "moon.fill")
        }
        .accessibilityLabel(dark ? "Light mode" : "Dark mode")
        .buttonBorderShape(.circle).buttonStyle(.glass).controlSize(.large)
      }.padding(.horizontal, 18).padding(.top, 4)
    }.preferredColorScheme(dark ? .dark : .light)
  }
}

struct MotionReference: View {
  @State private var speed = 0.48
  @State private var playing = false
  @State private var expanded = true
  @State private var count = 0
  @State private var saved = false
  @State private var position = ScrollPosition(edge: .top)
  @State private var offset: CGFloat = 0
  @Namespace private var group
  func backdrop(_ index: Int, _ width: CGFloat, _ height: CGFloat) -> some View {
    let hue = [0.57, 0.70, 0.06, 0.46][index % 4]
    return LinearGradient(
      colors: [
        Color(hue: hue, saturation: 0.76, brightness: 0.32),
        Color(hue: hue, saturation: 0.33, brightness: 0.90),
        Color(hue: hue, saturation: 0.81, brightness: 0.45),
      ],
      startPoint: .topLeading, endPoint: .bottomTrailing
    ).frame(width: width, height: height).accessibilityHidden(true)
  }
  var body: some View {
    GeometryReader { bounds in
      let width = bounds.size.width
      let height = bounds.size.height + bounds.safeAreaInsets.top + bounds.safeAreaInsets.bottom
      ZStack {
        ScrollView {
          LazyVStack(spacing: 0) {
            backdrop(0, width, height)
            ForEach(1..<12) { i in
              HStack(spacing: 0) {
                backdrop(i, width * 0.6, height * 0.48)
                backdrop(i + 1, width * 0.4, height * 0.48)
              }
            }
          }
        }.scrollPosition($position).scrollIndicators(.hidden)
          .onScrollGeometryChange(for: CGFloat.self) {
            $0.contentOffset.y
          } action: { _, v in
            offset = v
          }
          .ignoresSafeArea()
        LinearGradient(
          stops: [
            .init(color: .black.opacity(0.07), location: 0),
            .init(color: .black.opacity(0.20), location: 0.27),
            .init(color: .clear, location: 0.54),
            .init(color: .black.opacity(0.38), location: 1),
          ],
          startPoint: .top, endPoint: .bottom
        ).ignoresSafeArea().allowsHitTesting(false)
        VStack(alignment: .leading, spacing: 5) {
          Text("Liquid Glass").font(.system(size: 39, weight: .bold)).tracking(-1.5)
          Text(playing ? "Moving through the gallery" : "Scroll the gallery or press play.").font(
            .system(size: 16))
          Spacer()
        }.foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
          .padding(.top, 88).padding(.leading, 24).allowsHitTesting(false)
        VStack(spacing: 14) {
          Spacer()
          HStack {
            GlassEffectContainer(spacing: 18) {
              HStack(spacing: 8) {
                ForEach(0..<(expanded ? 3 : 1), id: \.self) { i in
                  let symbols = [
                    expanded ? "minus" : "plus", saved ? "heart.fill" : "heart", "forward.end",
                  ]
                  Button {
                    if i == 0 {
                      withAnimation(.snappy(duration: 0.34)) { expanded.toggle() }
                    } else if i == 1 {
                      saved.toggle()
                    } else {
                      withAnimation { position.scrollTo(y: offset + height * 0.48) }
                    }
                  } label: {
                    Image(systemName: symbols[i]).font(.system(size: 19)).frame(
                      width: 48, height: 48)
                  }.buttonStyle(.plain).glassEffect(.regular.interactive(), in: .circle)
                    .glassEffectID(i, in: group)
                    .accessibilityLabel(["Collapse", "Save", "Next backdrop"][i])
                }
              }
            }
            Spacer()
            Button {
              count += 1
            } label: {
              Text(count == 0 ? "A" : "\(count)").bold().foregroundStyle(.white)
                .frame(width: 36, height: 36).background(
                  .linearGradient(colors: [.orange, .pink], startPoint: .top, endPoint: .bottom),
                  in: Circle()
                )
                .rotationEffect(.degrees(playing ? 360 : 0))
                .animation(
                  playing ? .linear(duration: 7).repeatForever(autoreverses: false) : .default,
                  value: playing)
            }.buttonStyle(.plain).frame(width: 48, height: 48).glassEffect(in: .circle)
          }
          HStack(spacing: 14) {
            Button(playing ? "Pause" : "Play") { playing.toggle() }.buttonStyle(.glassProminent)
              .controlSize(.large).frame(width: 110)
            Slider(value: $speed).accessibilityLabel("Speed")
          }.padding(.horizontal, 10).frame(height: 60).glassEffect()
        }.padding(.horizontal, 20).padding(.bottom, 17)
      }
      .task(id: playing) {
        while playing && !Task.isCancelled {
          try? await Task.sleep(for: .milliseconds(50))
          if Task.isCancelled { break }
          position.scrollTo(y: offset > height * 5.25 ? 0 : offset + (55 + speed * 280) / 20)
        }
      }
    }
  }
}

struct ControlsReference: View {
  @State private var value = 0.48
  @State private var notifications = true
  @State private var selection = 1
  @State private var style = 0
  @State private var text = ""
  @State private var query = ""
  @State private var counter = 0
  var body: some View {
    NavigationStack {
      Form {
        Section("Buttons") {
          HStack {
            Button("Standard") { counter += 1 }.buttonStyle(.glass)
            Button("Prominent") { counter += 1 }.buttonStyle(.glassProminent)
            Button {
              counter += 1
            } label: {
              Image(systemName: "heart")
            }.buttonStyle(.glass)
          }.controlSize(.large)
          Text("Actions  \(counter)")
        }
        Section("Inputs") {
          Toggle("Notifications", isOn: $notifications)
          Slider(value: $value)
          Picker("View", selection: $selection) {
            Text("Day").tag(0)
            Text("Week").tag(1)
            Text("Month").tag(2)
          }.pickerStyle(.segmented)
          TextField("Name", text: $text).padding(10).glassEffect()
          Picker("Quality", selection: $style) {
            Text("Original").tag(0)
            Text("Balanced").tag(1)
            Text("Compact").tag(2)
          }.pickerStyle(.menu)
          HStack {
            Image(systemName: "magnifyingglass")
            TextField("Search", text: $query)
          }.padding(12).glassEffect()
        }
        Section("Glass") {
          HStack {
            Text("Regular").padding().glassEffect()
            Text("Clear").padding().glassEffect(.clear)
            Text("Tinted").padding().glassEffect(.regular.tint(.mint.opacity(0.4)))
          }
        }
      }.safeAreaPadding(.top, 60)
    }
  }
}

struct OverlaysReference: View {
  @State private var alert = false
  @State private var popover = false
  @State private var sheet = false
  @State private var result = "No selection"
  @ViewBuilder var actions: some View {
    Button("Save") { result = "Save" }
    Button("Share") { result = "Share" }.disabled(true)
    Button("Delete", role: .destructive) { result = "Delete" }
  }
  var body: some View {
    NavigationStack {
      VStack(spacing: 20) {
        Text("Overlays").font(.title.bold())
        Menu("Open menu") { actions }.buttonStyle(.glass)
        Text("Touch and hold").padding().glassEffect().contextMenu { actions }
        Button("Popover") { popover = true }.buttonStyle(.glass)
          .popover(isPresented: $popover) {
            Text("Photo details").padding(28).presentationCompactAdaptation(.popover)
          }
        Button("Bottom sheet") { sheet = true }.buttonStyle(.glass)
          .sheet(isPresented: $sheet) {
            Text("Photo details").presentationDetents([.medium, .large]).presentationDragIndicator(
              .visible)
          }
        Button("Alert") { alert = true }.buttonStyle(.glass)
          .alert("Remove photo?", isPresented: $alert) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { result = "Removed" }
          } message: {
            Text("This only changes the example.")
          }
        Text(result)
      }.controlSize(.large)
        .toolbar {
          ToolbarItemGroup(placement: .bottomBar) {
            Button {
              result = "Back"
            } label: {
              Image(systemName: "chevron.backward")
            }
            Spacer()
            Button {
              result = "Favorite"
            } label: {
              Image(systemName: "heart")
            }
            Button {
              result = "More"
            } label: {
              Image(systemName: "ellipsis")
            }
          }
        }
    }
  }
}
