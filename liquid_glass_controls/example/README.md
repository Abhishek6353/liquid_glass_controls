# Liquid Glass gallery

Run `flutter pub get` and `flutter run` from this directory. Use Auto for platform selection, Shader to request the Flutter effect and Blur for simplified rendering. The moon button changes appearance.

- In Showcase, play or scroll the backgrounds. Drag the speed slider and tap the avatar or the action group.
- In Controls, test inputs and the reduced-transparency option. Scroll down to compare the switches.
- In Overlays, try the menu, long press, popover, sheet, and alert. Save and Delete update local demonstration state only.

## Profile motion

Select a physical device with `flutter devices` and run the following from the example directory. Add `-d <device-id>` if multiple devices are attached.

```sh
flutter run --profile -t tool/profile_gallery.dart --dart-define=MOTION=true
```

Leave Showcase playing in the foreground. After nine seconds of warm-up, the tool measures three five-second windows and prints `GLASS_PROFILE` lines. Divide each frame count by five for approximate frames per second. A frame counts as over budget if its build or raster time exceeds one display refresh interval. Use `--dart-define=MODE=1` for Shader or `--dart-define=MODE=2` for Blur. Use the same device, backgrounds and display settings for comparisons.

## Example asset credits

The pub archive excludes the four comparison photos. The gallery draws its own landscapes offline when those files are absent. In the private repository, the gallery and standalone SwiftUI app share four photographs from the Flutter SDK. The files retain their original metadata. The project's MIT license covers its original code. See the [Flutter license](assets/FLUTTER_LICENSE) for the SDK notice.

- `coast.jpg` comes from the [Flutter image list example](https://github.com/flutter/flutter/tree/d3b14c876900e553bc736ca19295fc09e3853e8e/examples/image_list/images).
- `bay_bridge.jpg`, `boston.jpg` and `embarcadero.jpg` come from [Impeller test fixtures](https://github.com/flutter/flutter/tree/d3b14c876900e553bc736ca19295fc09e3853e8e/engine/src/flutter/impeller/fixtures). The embedded photo credits name Chinmay Garde.
