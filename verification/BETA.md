# Beta verification for 0.2.0-beta.2

The 24 December 2026 build adds switch-style press feedback, a slider shader and draggable tab and segment previews. This private candidate passed all 35 package and 7 gallery tests, formatting, static analysis and the publication dry run (91 KB, zero warnings). The iOS simulator build and Android ARM release APK both include all three shaders.

On an Android 16 emulator the gallery showed the new pressed surfaces, magnified slider track and moving selection lens. A menu selection returned Saved. The emulator initially displayed Android system process delays while the build ran. Use these captures for appearance only. Timing and physical device results below apply to beta.1. The new gestures still need physical device testing. The SwiftUI controls use system feedback, so the gestures can differ from Flutter.

## Previous results for 0.2.0-beta.1

**Private candidate.** The package and gallery pass the automated Flutter checks. Physical iOS, screen readers and the full SwiftUI comparison are still open. Keep `publish_to: none` in the working package.

Tested on 23 December 2026 with Flutter 3.47.2, Dart 3.13.2 and Xcode 26.6. The [previous report](CHECKS.md) contains the original side-by-side images and measurements.

## Package checks

Run `verification/tooling/check_beta.sh` from the repository root. It copies files from Git's index into a temporary directory, so stage the intended files first. It removes the publication guard only in that copy. It never uploads a package.

| Check | Result |
| --- | --- |
| Clean package dry run | 85 KB compressed, zero warnings. Both shaders, Swift Package Manager manifest, podspec, privacy manifest, MIT license and example asset notice included. No comparison JPEGs or signing files found. |
| Formatting and static analysis | 22 Dart files formatted, no analyzer issues. |
| Tests with the photos absent | All 29 plugin tests and 6 gallery tests passed. Includes a missing-photo fallback, consuming app shaders, menu semantics, RTL, disabled controls, reduced motion, high contrast, large text and layout checks. |
| API reference | `dart doc` completed without warnings or errors. |
| Independent Flutter app | Extracted the beta source ZIP, used a path dependency and ran the README preferences widget inside a backdrop group. Analysis and the switch interaction test passed. |
| iOS release build | `flutter build ios --release --no-codesign` produced an unsigned app with iOS 15.0 as its deployment target. No physical iOS installation. |
| Android release build | Verified the APK signature, API 24 minimum, both ARM architectures, both shaders and the absence of JPEGs. The test build uses debug signing and a separate application ID ending in `.betaqa`. |

The repository and standalone SwiftUI comparison use the same photos. The pub archive leaves those out. The example draws local landscapes without downloading assets. The private GitHub link in the pubspec will be inaccessible to outside readers. Provide public support information before the public release without changing repository visibility.

## Android

The release-mode gallery ran on a physical Android 12 phone (RMX3690, API 31, 60 Hz) and Android 7.0 emulator (API 24). UI Automator checks on both devices covered the Notifications switch, Standard button callback, slider drag from 48% to 78%, menu Save, alert cancellation, long press, disabled Share, and Back dismissal of the popover and sheet.

Two failures were fixed and retested. Open menu and Touch and hold now have distinct accessibility bounds. Share reports both enabled and clickable as false. Tapping it leaves the menu open and Save still returns the selected action. These assertions check the accessibility tree. TalkBack speech and focus order require a separate check.

### Motion on the 60 Hz phone

The [profiling tool](../liquid_glass_controls/example/tool/profile_gallery.dart) continuously scrolled the photo gallery in profile mode. Before grouping, the last two five-second samples produced 71 and 74 frames. Grouping with refraction still active produced 127–130 frames per five seconds. Auto with adaptive blur produced the following results after a nine-second warm-up.

| Five-second sample | Frames | Approx. fps | Build p95 | Raster p95 | Over 16.67 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 286 | 57.2 | 1.89 ms | 30.15 ms | 99 |
| 2 | 289 | 57.8 | 1.81 ms | 18.46 ms | 92 |
| 3 | 291 | 58.2 | 1.81 ms | 18.35 ms | 95 |

A build or raster duration exceeded one refresh interval on 286 of 866 frames. Frame counts measure throughput, so they cannot establish smooth delivery of every frame. The initial run had a shorter warm-up. These samples apply only to this scene and phone. Adaptive blur reduces surface refraction to keep the scene responsive. See [reproduction instructions](../liquid_glass_controls/example/README.md).

## iOS comparison

Use the [reference instructions](../reference/README.md) with an iPhone 17 Pro simulator running iOS 26.5. All three tests passed across the final targeted runs against a Flutter debug gallery and a standalone SwiftUI reference.

- The native input test verifies both Notifications transitions and a Volume drag in the Flutter host.
- The dark-mode comparison taps each end of the switch twice in each app, checks all four transitions, opens the context menu, verifies disabled Share and selects Save. The gallery now updates its own window appearance when a user changes theme. Its context menu stayed dark in the new capture. The plugin leaves the host app's window appearance alone.
- The gallery test covers playback, controls, the picker, menus, popovers, sheets and alerts. In a repeat run XCTest reported an invalid hit point during playback and missed Pause. The test now taps the visible button center and waits for the resting label and Play button to return.

The gallery's floating tabs are wider than SwiftUI's TabView. Its playback bar sits higher. Slider adornments, menu icons and presentation content differ. The Android fallback has different edge highlights and motion. The captures do not establish exact visual parity.

## Remaining device checks

1. Run on an authorized physical iPhone with iOS 26 or later. Check press feedback, drag and cancellation, keyboard focus, native view scrolling and frame timing. Repeat on a high-refresh display when available.
2. Exercise the Flutter fallback on iOS 15–18. The negative capability test simulates an unavailable native renderer. The installed simulator runtime was 26.5 only.
3. Walk through all tabs and overlays with VoiceOver and TalkBack. Check labels, focus order, slider increments, disabled items, dismissal and return of focus. Repeat with system accessibility settings for larger text, reduced motion and reduced transparency.
4. Compare every component and state in light and dark appearance with equivalent content. In particular, check text editing, search, picker changes, destructive actions, toolbar, custom content, and animation timing. Record any accepted visual differences before releasing.
5. Recheck the public archive, name, support link and uploader account before any public upload. The dry run does not reserve the name or confirm server acceptance.
