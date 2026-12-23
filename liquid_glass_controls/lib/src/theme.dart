import 'package:flutter/cupertino.dart';

/// Automatic prefers system glass on iOS 26+. Flutter requests the live
/// shader where possible. Blur opts out of refraction on every platform.
enum GlassRenderer { automatic, flutter, blur }

enum GlassVariant { regular, clear }

/// Shared preferences. Place above the navigator to include modal routes.
class GlassTheme extends InheritedWidget {
  const GlassTheme({
    super.key,
    required super.child,
    this.renderer = GlassRenderer.automatic,
    this.accentColor,
    this.reduceTransparency = false,
  });

  final GlassRenderer renderer;
  final Color? accentColor;
  final bool reduceTransparency;

  static GlassTheme? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassTheme>();

  static GlassRenderer rendererOf(BuildContext context) =>
      maybeOf(context)?.renderer ?? GlassRenderer.automatic;

  static Color accentOf(BuildContext context) => CupertinoDynamicColor.resolve(
    maybeOf(context)?.accentColor ?? CupertinoTheme.of(context).primaryColor,
    context,
  );

  static bool opaqueOf(BuildContext context) =>
      MediaQuery.highContrastOf(context) ||
      (maybeOf(context)?.reduceTransparency ?? false);

  @override
  bool updateShouldNotify(GlassTheme oldWidget) =>
      renderer != oldWidget.renderer ||
      accentColor != oldWidget.accentColor ||
      reduceTransparency != oldWidget.reduceTransparency;
}

@immutable
class GlassStyle {
  const GlassStyle({
    this.radius = 24,
    this.variant = GlassVariant.regular,
    this.tint,
    this.blur = 10,
    this.refraction = 1,
    this.shadow = true,
  }) : assert(radius >= 0),
       assert(blur >= 0 && blur <= 80),
       assert(refraction >= 0 && refraction <= 3);

  /// A large radius produces a capsule. Square bounds then form a circle.
  final double radius;
  final GlassVariant variant;
  final Color? tint;

  /// Gaussian sigma for the fallback. System glass controls its own optics.
  final double blur;

  /// Edge displacement multiplier for the Flutter shader.
  final double refraction;
  final bool shadow;
}

Duration glassDuration(BuildContext context, [int ms = 230]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

bool glassDark(BuildContext context) =>
    CupertinoTheme.brightnessOf(context) == Brightness.dark;
