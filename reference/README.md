# SwiftUI reference and comparison

Open [GlassReference.xcodeproj](ios/GlassReference.xcodeproj) with Xcode 26. The **GlassReference** scheme is a standalone SwiftUI app. It imports the same photographs as the Flutter gallery from `liquid_glass_controls/example/assets`. Keep those two folders next to each other.

The reference stays in SwiftUI even when the top selector changes. The selector is present to reserve the same area over the scrolling photo. The ordinary controls use SwiftUI defaults, glass styles, standard pickers and native presenters. The reference tab bar is the system TabView. The package's tab strip is a separate SwiftUI view so Flutter can own the route content.

## Repeat the simulator capture

Use an iPhone 17 Pro simulator on iOS 26.5, portrait, default text size, light appearance and English. The UI test uses coordinates calibrated to this device and both apps must be installed. Other display settings require recalibration.

1. Build and run GlassReference on the simulator.
2. Run `flutter pub get` and `flutter run` in the Flutter example on that simulator. Leave the app installed.
3. In Xcode, run the **GlassChecks** test scheme on the same simulator. The gallery test launches each application and saves named screenshots in the result bundle. It checks the moving state, controls, button callback and presentations. The native inputs test uses the Notifications and Volume accessibility labels to check switch values and a slider drag in the Flutter app. The switch and menu test selects dark mode in both apps, taps the left and right sides of the switch track twice each, long presses the context menu, checks that Share is disabled and chooses Save.
4. Review the screenshots and any video of the interactions. A passing automation run alone does not establish visual parity.

The [verification summary](../verification/CHECKS.md) describes the observed differences and outstanding device checks. The [isolated toggle reference](../verification/Reference.swift) shows the earlier switch comparison setup.
