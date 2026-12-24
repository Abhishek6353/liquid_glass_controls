## 0.2.0-beta.2

* Added switch-style expansion, directional highlights and release feedback to interactive Flutter controls and overlay actions.
* Added a dedicated refracting slider thumb and a draggable selection lens for tabs and segmented controls.
* Enabled native interactive glass on more SwiftUI surfaces. Kept the original switch implementation.
* Added gesture regression tests and a consuming-app check for the new slider shader.

## 0.2.0-beta.1

* Added `GlassBackdropGroup` to share blur across non-overlapping controls. In Android Auto mode the group can drop refraction when raster frames repeatedly miss their budget.
* Skipped unnecessary backdrop filters behind fully opaque tints and improved accessibility labels for text buttons.
* Separated adjacent menu accessibility targets and removed tap actions from disabled menu items.
* Updated the native floating tabs to honor reduced motion.
* Added a gallery performance tool and regression tests for accessibility, gestures, layout and fallbacks.
* Excluded comparison photographs from the public archive. The example draws original landscapes when no photos are present.

## 0.2.0-dev.1

* Added glass surfaces and groups, buttons, inputs, navigation and presentations.
* Added per-app renderer selection, live backdrop refraction and blur fallback.
* Expanded the example into three interactive tabs and kept the original switch comparison.
* Added interaction and accessibility tests and an independent SwiftUI gallery.

## 0.1.0-dev.1

* Introduced the controlled GlassSwitch preview with SwiftUI and Flutter renderers.
