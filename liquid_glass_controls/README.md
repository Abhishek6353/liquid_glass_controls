# Liquid Glass Controls

A Flutter plugin for touch-responsive glass controls on iOS and Android. Use a native SwiftUI control where available, or let Flutter render the lens, highlights, and motion. Both paths expose the same Dart widget API.

## Device demos

[Watch the Samsung Galaxy S24 screen recording on Google Drive](https://drive.google.com/file/d/1kUgv0C3UFEEt697CVDzsLTp1_arMLUII/view?usp=sharing)

![Switch press and drag on an iPhone 14 and Samsung Galaxy S24](doc/switch-comparison.gif)

*Physical-device recordings of the Notifications switch. On the left, iOS hosts a SwiftUI toggle. On the right, Flutter renders the switch on Android.*

[Components](#components) · [Rendering modes](#rendering-modes) · [Run the gallery](#run-the-gallery) · [Changelog](CHANGELOG.md)

## Installation

Version `0.2.0-beta.2` is a private beta candidate. To use it before publication on pub.dev, clone the repository and point your app’s `pubspec.yaml` at the directory containing the plugin’s own `pubspec.yaml`. For example, if the repository and your app are siblings:

```yaml
dependencies:
  liquid_glass_controls:
    path: ../liquid_glass_controls/liquid_glass_controls
```

Run `flutter pub get` and rebuild your app. The package declares its shaders. For a Git dependency, see the [repository installation instructions](https://github.com/Abhishek6353/liquid_glass_controls#install-the-private-beta).

**Requirements:** Flutter 3.44+, Dart 3.12+ within the Dart 3 series, and Android API 24+ or iOS 15+. Building for iOS requires Xcode 26+. The minimum iOS 15 target still needs device verification.

## Quick start

This complete example shows a labeled switch. The parent owns the value and updates it when a tap or drag completes.

```dart
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';

void main() => runApp(const CupertinoApp(home: Preferences()));

class Preferences extends StatefulWidget {
  const Preferences({super.key});

  @override
  State<Preferences> createState() => _PreferencesState();
}

class _PreferencesState extends State<Preferences> {
  bool notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExcludeSemantics(child: Text('Notifications')),
            GlassSwitch(
              value: notificationsEnabled,
              semanticLabel: 'Notifications',
              onChanged: (value) => setState(() => notificationsEnabled = value),
            ),
          ],
        ),
      ),
    );
  }
}
```

Use a `CupertinoApp` or provide Cupertino localizations in your app. Allow 87 × 52 logical pixels for the switch so the thumb has room to expand around its 63 × 28 track. Give sliders and bars a bounded width. Set `onChanged` to `null` to disable the switch.

## Components

| Area | Public API |
| --- | --- |
| Surfaces | `GlassContainer`, `GlassGroup`, `GlassBackdropGroup`, `GlassStyle`, `GlassVariant`, `GlassTheme`, `GlassRenderer` |
| Buttons | `GlassButton`, `GlassButton.custom`, `GlassIconButton`, `GlassButtonGroup`, `GlassAction` |
| Inputs | `GlassSwitch`, `GlassSlider`, `GlassSegmentedControl<T>`, `GlassTextField`, `GlassPicker<T>`, `GlassOption<T>` |
| Navigation | `GlassTabBar`, `GlassTab`, `GlassNavigationBar`, `GlassToolbar`, `GlassSearchBar` |
| Presentations | `GlassMenu`, `GlassContextMenu`, `GlassPresentation.popover`, `GlassPresentation.sheet`, `showGlassPopover`, `showGlassSheet`, `showGlassAlert` |

The [showcase](example/lib/main.dart) and [component pages](example/lib/pages.dart) exercise these APIs. Give each option a unique value and keep the selection among the options. Supply both an icon widget and an SF Symbol name for native icon actions. Supplying a custom widget without a system symbol keeps that widget in Flutter.

## Rendering modes

- **Auto** uses the system SwiftUI implementations on iOS 26+ for standard buttons, the switch, slider, picker, segmented picker, text editing, menus and structured sheets and popovers. The alert uses UIKit. Search, grouped actions, toolbars and floating tabs use SwiftUI compositions. The floating tab strip sits above Dart pages. Navigation layout and routing stay in Flutter.
- **Shader** requests Flutter rendering, including on iOS 26+. A runtime capability check enables the backdrop shader. A clipped Gaussian blur, tint and edge highlights provide the fallback. The switch and slider each have a dedicated track shader. The switch models a light or dark background around the track.
- **Blur** selects the simplified Flutter path with an opaque switch thumb. The app can set `GlassTheme(reduceTransparency: true, child: ...)` for solid surfaces. High contrast selects solid Flutter surfaces and reduced motion skips package-controlled animations.

Use `GlassTheme` above the navigator for an app-wide choice. The controls inherit the theme. A custom child keeps its Flutter state and gestures over a passive native background where supported. Custom geometry and optical settings can select the Flutter path. The Flutter shader simulates Apple's optics and differs in refraction, edges and motion. The Flutter gallery's interactive group uses a continuous curved outline that separates into individual lenses at wide spacing.

```dart
GlassButton.custom(
  semanticLabel: 'Profile',
  width: 52,
  height: 52,
  style: const GlassStyle(radius: 26, variant: GlassVariant.clear),
  onPressed: openProfile,
  child: const Icon(CupertinoIcons.person_fill),
)
```

Supply a Flutter text controller or focus node for precise selection, focus, composition or programmatic edits. This keeps the input in Flutter. The native field owns its text between edits and sends changes and submissions to Dart. Native controls that need immediate press or drag feedback reserve gestures starting inside their bounds. Begin a parent scroll outside those controls.

## Touch and accessibility

The Flutter renderer uses the switch’s expansion and release timing across the controls. Press a button and move slightly to steer its highlights. Hold a slider thumb to see the track bend through it. Drag across a tab bar or segmented control to preview a choice, then lift to select. Canceling a drag leaves the previous selection in place. Fields keep text and the caret stationary while the border responds. Native controls retain their system gestures.

For an interactive custom surface, use `GlassContainer(interactive: true, child: ...)`. It observes pointer events without taking over the child’s gestures. Standard buttons handle this automatically. Leave passive panels at their default. Reduced motion disables expansion and travel, while reduced transparency and high contrast keep controls solid.

## Performance on Android

Wrap a set of non-overlapping glass controls in `GlassBackdropGroup` to share backdrop work. Keep overlapping surfaces in separate groups so each sees the correct background.

```dart
GlassBackdropGroup(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GlassButton(label: 'Cancel', onPressed: cancel),
      const SizedBox(width: 12),
      GlassButton(label: 'Save', prominent: true, onPressed: save),
    ],
  ),
)
```

In Android profile and release builds, Auto can switch a group from surface refraction to shared blur for the rest of that group's lifetime. It does so when at least 18 of 24 consecutive animation frames spend more than 1.5 refresh intervals rasterizing. This trades some edge detail for smoother motion. The switch keeps its own renderer. Set `adaptive: false` to disable this change or `enabled: false` to disable grouping entirely. Use the [gallery profiler](example/README.md) to measure the effect on your device.

## Overlays

Use `GlassPresentation.sheet` and `GlassPresentation.popover` for a title, message and actions. For live Flutter content, call `showGlassSheet<T>` or `showGlassPopover<T>` and return a result with `Navigator.pop(context, result)`. Use the invoking widget's context to anchor a popover. Attach the supplied scroll controller to a sheet's primary list. Flutter presentations use Flutter routes and can differ in transition, position and dismissal from the system versions. The Flutter picker uses an action sheet. The confirmation helper returns true only when the user confirms.

## Run the gallery

From the package directory:

```sh
cd example
flutter pub get
flutter run
```

**Showcase** places controls over moving backgrounds. **Controls** lets you try the inputs, compare switches, and change transparency. **Overlays** demonstrates menus, sheets, popovers, and alerts. Use the renderer selector to compare Auto, Shader, and Blur on the same device.

## Verification

From the package directory, run `flutter analyze` and `flutter test`. Run `flutter test` again from `example/` for gallery coverage. The gallery has been exercised on an iPhone 14, a Galaxy S24, an iOS 26.5 simulator, and an Android API 24 emulator. Screen-reader testing and component-by-component SwiftUI comparisons are ongoing.

## License

The original source code uses the [MIT license](LICENSE). The optional comparison photos have [separate credits](example/README.md). This independent project has no affiliation with Apple.
