import SwiftUI

// Use as the app entry point of a separate, unstyled iOS app.
@main
struct SwitchReference: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var enabled = true

    var body: some View {
        Form {
            Toggle("Notifications", isOn: $enabled)
        }
    }
}
