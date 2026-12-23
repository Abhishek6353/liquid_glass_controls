# Liquid Glass Controls for Flutter

A Flutter plugin for iOS and Android with buttons, inputs, floating navigation, menus and custom glass surfaces. It uses native SwiftUI controls where supported on iOS 26+, Flutter shaders on other supported devices and a blur fallback. Flutter owns your app state and routes.

[API and examples](liquid_glass_controls/README.md) · [SwiftUI reference](reference/README.md) · [Beta checks](verification/BETA.md) · [Comparison results](verification/CHECKS.md)

![Android gallery showing the showcase, controls and overlay examples](verification/gallery/gallery.png)

## Run the gallery

Use Flutter 3.44+ and Dart 3.12+. iOS builds require Xcode 26+. The project targets iOS 15+ and Android API 24+. The gallery ran on an Android API 24 emulator. Testing on iOS 15 is still pending.

```sh
cd liquid_glass_controls/example
flutter pub get
flutter run
```

Try Play over the moving photos, drag the slider or open the Overlays tab. The Auto, Shader and Blur selector lets you compare rendering modes. The moon button switches appearance. Scroll to the bottom of Controls to compare switches.

## Use the private beta

The package lives in the `liquid_glass_controls` subdirectory. With read access to this repository and Git authenticated for GitHub, add this to your app's `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  liquid_glass_controls:
    git:
      url: https://github.com/Abhishek6353/liquid_glass_controls.git
      ref: main
      path: liquid_glass_controls
```

For reproducible builds, replace `main` with a commit SHA. The [package guide](liquid_glass_controls/README.md) also covers local installation.

## Status and license

Version `0.2.0-beta.1` is a private beta candidate. Upload to pub.dev is disabled while device checks and SwiftUI comparisons continue. This independent project has no affiliation with Apple.

The original source code is available under the [MIT license](LICENSE). [Example asset credits](liquid_glass_controls/example/README.md) and the [Flutter license](liquid_glass_controls/example/assets/FLUTTER_LICENSE) accompany the demo.
