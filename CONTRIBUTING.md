# Contributing to Liquid Glass Controls

Please describe the behavior you want to change and how to reproduce it. For renderer or gesture bugs, include the device and OS, Flutter version, package version or commit, and the gallery mode (Auto, Shader, or Blur). A short screen recording helps with press and drag issues. [Open a GitHub issue](https://github.com/Abhishek6353/liquid_glass_controls/issues/new)

## Repository layout

| Directory | Contents |
| --- | --- |
| [liquid_glass_controls](liquid_glass_controls) | Flutter package, iOS bridge, shaders, and tests |
| [liquid_glass_controls/example](liquid_glass_controls/example) | Interactive gallery and profiling entry point |
| [reference](reference) | Standalone SwiftUI app and iOS comparison tests |
| [verification](verification) | Device checks, comparison captures, and release tooling |

## Run the checks

From the repository root, run the package and gallery checks.

```sh
cd liquid_glass_controls
flutter pub get
(cd example && flutter pub get)
flutter analyze
flutter test
(cd example && flutter test)
```

For changes to rendering or gestures, also run the gallery on the affected platform. In your pull request, summarize the change and list the modes and devices you checked. See the [gallery instructions](liquid_glass_controls/example/README.md) and [SwiftUI reference instructions](reference/README.md).
