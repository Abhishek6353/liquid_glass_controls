# Liquid Glass Controls

A Flutter UI library for iOS and Android. Build switches, sliders, floating tabs, and menus that respond to a press or drag. Supported controls use SwiftUI on iOS 26+. On Android and earlier iOS versions, Flutter draws the glass. Your app owns the state, callbacks, and routes.

## Device demos

[Watch the Samsung Galaxy S24 screen recording on Google Drive](https://drive.google.com/file/d/1kUgv0C3UFEEt697CVDzsLTp1_arMLUII/view?usp=sharing)

![A switch being held and dragged on an iPhone 14 and a Samsung Galaxy S24](liquid_glass_controls/doc/switch-comparison.gif)

*Switch comparison: iPhone 14 on the left (SwiftUI), Galaxy S24 on the right (Flutter).*

[Package guide](liquid_glass_controls/README.md) · [Gallery source](liquid_glass_controls/example/lib/main.dart) · [Changelog](liquid_glass_controls/CHANGELOG.md) · [MIT license](LICENSE)

## Try the gallery

From the repository root, run the example on an iOS or Android device.

```sh
cd liquid_glass_controls/example
flutter pub get
flutter run
```

Open **Controls** and hold the Notifications switch, then drag the Volume slider to see the track through the lens. Open **Overlays** to try a menu, popover, or sheet. Use the renderer selector at the top to compare Auto, Shader, and Blur.

## Install the private beta

**Current candidate:** `0.2.0-beta.2`. The package is available from this repository to developers with read access. Publication to pub.dev is pending.

Add the dependency to your app’s `pubspec.yaml`, then run `flutter pub get`. Use a commit SHA in place of `main` to pin a build.

```yaml
dependencies:
  liquid_glass_controls:
    git:
      url: https://github.com/Abhishek6353/liquid_glass_controls.git
      ref: main
      path: liquid_glass_controls
```

Import the package and bind a switch to a boolean in your widget’s state.

```dart
import 'package:liquid_glass_controls/liquid_glass_controls.dart';

// Inside a State object's build method:
return GlassSwitch(
  value: notificationsEnabled,
  semanticLabel: 'Notifications',
  onChanged: (value) => setState(() => notificationsEnabled = value),
);
```

## Components

| Area | Included controls |
| --- | --- |
| Actions and inputs | Buttons, icon buttons, switches, sliders, segmented controls, pickers, text fields |
| Navigation | Floating tab bars, navigation bars, toolbars, search bars |
| Overlays | Menus, context menus, popovers, sheets, confirmation alerts |
| Custom surfaces | Glass containers, grouped controls, configurable tint, radius, and refraction |

## Compatibility

| Target | Requirements |
| --- | --- |
| Flutter | Flutter 3.44+ and Dart 3.12+ within the Dart 3 series |
| iOS | Deployment target 15.0+, built with Xcode 26+. Native glass requires iOS 26+ |
| Android | API 24+. Uses Flutter shaders with a blur fallback |

The gallery has run on an iPhone 14 and a Galaxy S24. The minimum iOS 15 target still needs device verification. For per-control differences and test coverage, see the [SwiftUI comparison results](verification/CHECKS.md) and [beta checks](verification/BETA.md).

## License

The original library code is licensed under [MIT](LICENSE). Gallery photographs have [separate credits](liquid_glass_controls/example/README.md#example-asset-credits). Liquid Glass Controls is an independent project.
