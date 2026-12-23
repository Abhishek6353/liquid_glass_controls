# Testing Liquid Glass Controls

See the [beta results](BETA.md) for updated coverage and device timings. Run the Flutter checks from the repository root.

```sh
cd liquid_glass_controls
flutter pub get
(cd example && flutter pub get)
flutter analyze
flutter test
(cd example && flutter test)
```

## Recorded results for 0.2.0-dev.1

The 18 package and 5 example tests passed on Flutter 3.47.2. The two [iOS UI tests](../reference/ios/GlassChecks.swift) passed on an iPhone 17 Pro simulator running iOS 26.5. They cover the gallery and the native Notifications and Volume controls. See the [reference project](../reference/README.md) to repeat the iOS checks. Android captures use an Android 16 arm64 emulator.

- [Showcase comparison](gallery/reference.png) and [input comparison](gallery/controls.png) show SwiftUI, Flutter on iOS, and Flutter on Android. The Flutter tab strip is wider and the playback controls sit higher. The Android renderer approximates the native refraction and motion.
- The isolated switch sheets in [light](comparison-light.png) and [dark](comparison-dark.png) show standalone SwiftUI, SwiftUI hosted in Flutter, and the Flutter shader. The resting tracks each measured 63 × 28 points. The shader shows different edge colors and shadows during a hold.
- For the Android switch see [light](android-light.png) and [dark](android-dark.png). One earlier iOS coordinate tap left the switch on. The separate test that locates Notifications by label verified both transitions.

The full local verification archive includes raw recordings, reports and per-device captures. The optional `tooling/render.sh` script needs those original recordings. To measure the included switch sheets on macOS, run `xcrun swift tooling/Measure.swift comparison-light.png comparison-dark.png` from this directory.

## Original release checklist for 0.2.0-dev.1

Compare each component with SwiftUI in light and dark appearance, including drags, cancellation, disabled states and transitions. Check short taps across the switch thumb and track, VoiceOver, TalkBack, large text, reduced motion and reduced transparency. Measure rendering on physical devices and check pre-26 iOS, Android API 24 and the automatic fallback on devices without shader filters. The simulator checks alone cannot establish visual parity or performance.
