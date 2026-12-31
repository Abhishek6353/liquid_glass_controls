# Liquid Glass Controls

Touch-responsive glass controls for Flutter on iOS and Android. Build switches, sliders, floating tabs, menus, and custom glass surfaces with one Dart API. On iOS 26+, supported controls use SwiftUI. On Android and earlier iOS versions, Flutter renders the effect with shaders and a blur fallback.

**Release status** · `0.2.0-beta.2` is available from GitHub. The pub.dev release is pending.

[Package guide](liquid_glass_controls/README.md) · [Example app](liquid_glass_controls/example) · [Changelog](liquid_glass_controls/CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [MIT license](LICENSE)

## Device demos

| Samsung Galaxy S24 · Flutter | iPhone 14 · SwiftUI |
| :---: | :---: |
| ![Full Liquid Glass Controls gallery demo on the Galaxy S24](docs/demos/android-full.webp) | ![Full Liquid Glass Controls gallery demo on the iPhone 14](docs/demos/ios-full.webp) |
| [Android MP4](docs/demos/android.mp4) | [iPhone MP4](docs/demos/ios.mp4) |

## Installation

Add the Git dependency to your app’s `pubspec.yaml`, then run `flutter pub get` and rebuild the app. To pin a specific revision, replace `main` with a commit SHA.

```yaml
dependencies:
  liquid_glass_controls:
    git:
      url: https://github.com/Abhishek6353/liquid_glass_controls.git
      ref: main
      path: liquid_glass_controls
```

## Quick start

Import the package and bind a switch to your widget’s state. The app owns the value and updates it when the user changes the switch.

```dart
import 'package:liquid_glass_controls/liquid_glass_controls.dart';

// Inside a State object's build method:
return GlassSwitch(
  value: notificationsEnabled,
  semanticLabel: 'Notifications',
  onChanged: (value) => setState(() => notificationsEnabled = value),
);
```

The package guide includes a [complete runnable example](liquid_glass_controls/README.md#quick-start) and explains how to use the widgets with Cupertino localizations.

## Components

| Area | Included controls |
| --- | --- |
| Actions and inputs | Buttons, icon buttons, switches, sliders, segmented controls, pickers, text fields, pickers |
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

## Try the gallery

From the repository root, run the example on an iOS or Android device.

```sh
cd liquid_glass_controls/example
flutter pub get
flutter run
```

Open **Controls** and hold the Notifications switch, then drag the Volume slider to see the track through the lens. Open **Overlays** to try a menu, popover, or sheet. Use the renderer selector at the top to compare Auto, Shader, and Blur.

## Support and contributions

For a bug report, include the package revision, Flutter version, device and OS, rendering mode, and steps to reproduce it. See the [contribution guide](CONTRIBUTING.md) for the repository layout and local checks. [Open an issue](https://github.com/Abhishek6353/liquid_glass_controls/issues/new)

## License

The original library code is licensed under [MIT](LICENSE). Liquid Glass Controls is an independent project.
