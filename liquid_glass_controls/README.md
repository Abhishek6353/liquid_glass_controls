# Liquid Glass Controls

A Flutter plugin for iOS and Android. Version `0.2.0-beta.1` is a beta candidate. It includes live glass surfaces, buttons, inputs, navigation and overlays. App state, callbacks and routes stay in Dart.

## Try the gallery

Use Flutter 3.44+ and Dart 3.12+. This candidate was built with Flutter 3.47.2. The iOS target starts at 15.0 and requires Xcode 26 or later to compile the SwiftUI sources. Android targets API 24 and later. Android API 24 has been checked on an emulator. The iOS 15 minimum is unverified.

```sh
flutter pub get
cd example
flutter pub get
flutter run
```

**Showcase** puts controls over moving landscapes. The repository also includes optional comparison photos, which are excluded from the pub archive. Tap Play, drag the slider, collapse the action group, or tap the avatar. **Controls** includes the switch comparison, inputs, tint variants and reduced transparency. **Overlays** includes structured and custom presentations.

## Add the local dependency

The beta candidate is unpublished. Place the package beside your app and add this dependency to the app's pubspec. Run `flutter pub get` and rebuild the app. The shaders are declared by the package.

```yaml
dependencies:
  liquid_glass_controls:
    path: ../liquid_glass_controls
```

```dart
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';

class Preferences extends StatefulWidget {
  const Preferences({super.key});

  @override
  State<Preferences> createState() => _PreferencesState();
}

class _PreferencesState extends State<Preferences> {
  bool notifications = true;
  double volume = .48;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      GlassSwitch(
        value: notifications,
        semanticLabel: 'Notifications',
        onChanged: (v) => setState(() => notifications = v),
      ),
      GlassSlider(
        semanticLabel: 'Volume',
        value: volume,
        onChanged: (v) => setState(() => volume = v),
      ),
      GlassButton(
        label: 'Done',
        prominent: true,
        onPressed: () => Navigator.maybePop(context),
      ),
    ],
  );
}
```

Use a CupertinoApp or another app with Cupertino localizations. Let the switch occupy 87 × 52 logical pixels so its 63 × 28 track has room for the expanding thumb. Give bars and sliders a bounded width. Set the relevant action callback to null to disable a control.

## Components

| Area | Public API |
| --- | --- |
| Surfaces | `GlassContainer`, `GlassGroup`, `GlassBackdropGroup`, `GlassStyle`, `GlassVariant`, `GlassTheme`, `GlassRenderer` |
| Buttons | `GlassButton`, `GlassButton.custom`, `GlassIconButton`, `GlassButtonGroup`, `GlassAction` |
| Inputs | `GlassSwitch`, `GlassSlider`, `GlassSegmentedControl<T>`, `GlassTextField`, `GlassPicker<T>`, `GlassOption<T>` |
| Navigation | `GlassTabBar`, `GlassTab`, `GlassNavigationBar`, `GlassToolbar`, `GlassSearchBar` |
| Presentations | `GlassMenu`, `GlassContextMenu`, `GlassPresentation.popover`, `GlassPresentation.sheet`, `showGlassPopover`, `showGlassSheet`, `showGlassAlert` |

The [showcase](example/lib/main.dart) and [component pages](example/lib/pages.dart) exercise these APIs. Give each option a unique value and keep the selection among the options. Supply both an icon widget and an SF Symbol name for native icon actions. Supplying a custom widget without a system symbol keeps that widget in Flutter.

## Rendering choices

- **Auto** uses the system SwiftUI implementations on iOS 26+ for standard buttons, the switch, slider, picker, segmented picker, text editing, menus and structured sheets and popovers. The alert uses UIKit. Search, grouped actions, toolbars and floating tabs use SwiftUI compositions. The floating tab strip sits above Dart pages. Navigation layout and routing stay in Flutter.
- **Shader** requests Flutter rendering, including on iOS 26+. A runtime capability check enables the backdrop shader. A clipped Gaussian blur, tint and edge highlights provide the fallback. The switch has its own track shader. It models a light or dark background around the track.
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

## Verification

Run `flutter analyze` and `flutter test` here, then `flutter test` in the example. The gallery has been exercised on an iOS 26.5 simulator, an Android 12 phone and an Android 7.0 emulator. Physical iOS, older iOS releases, screen readers and component-by-component visual parity remain under review.

## License

The original source code uses the [MIT license](LICENSE). The optional comparison photos have [separate credits](example/README.md). This independent project has no affiliation with Apple.
