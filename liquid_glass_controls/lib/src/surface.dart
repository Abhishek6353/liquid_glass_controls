import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'platform.dart';
import 'theme.dart';
import 'backdrop_group.dart';

/// A live backdrop with a Flutter child. The child owns its input and semantics.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.style = const GlassStyle(),
    this.padding = EdgeInsets.zero,
    this.width,
    this.height,
    this.interactive = false,
  });
  final GlassStyle style;
  final EdgeInsetsGeometry padding;
  final Widget child;
  final double? width, height;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final decoration = AdaptiveControl(
      kind: 'surface',
      passive: true,
      native:
          !GlassTheme.opaqueOf(context) &&
          style.refraction == 1 &&
          style.blur == 10,
      data: {
        'radius': style.radius,
        'clear': style.variant == GlassVariant.clear,
        'tint': CupertinoDynamicColor.maybeResolve(
          style.tint,
          context,
        )?.toARGB32(),
      },
      fallback: FlutterGlass(style: style),
    );
    final content = SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: decoration),
          Padding(padding: padding, child: child),
        ],
      ),
    );
    return interactive ? GlassResponse(child: content) : content;
  }
}

class GlassResponse extends StatefulWidget {
  const GlassResponse({super.key, required this.child});
  final Widget child;
  @override
  State<GlassResponse> createState() => _GlassResponseState();
}

class _GlassResponseState extends State<GlassResponse> {
  bool down = false;
  void _change(bool next) {
    if (mounted && next != down) setState(() => down = next);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _change(true),
    onPointerCancel: (_) => _change(false),
    onPointerUp: (_) => _change(false),
    onPointerMove: (e) {
      if (e.delta.distance > 6) _change(false);
    },
    child: AnimatedScale(
      scale: down && !MediaQuery.disableAnimationsOf(context) ? 1.035 : 1,
      curve: Curves.easeOutCubic,
      duration: glassDuration(context, down ? 105 : 225),
      child: widget.child,
    ),
  );
}

class FlutterGlass extends StatefulWidget {
  const FlutterGlass({super.key, required this.style});
  final GlassStyle style;
  @override
  State<FlutterGlass> createState() => _FlutterGlassState();
}

class _FlutterGlassState extends State<FlutterGlass> {
  static Future<ui.FragmentProgram?>? _program;
  ui.FragmentShader? _shader;
  bool _tried = false;

  static Future<ui.FragmentProgram?> _load() async {
    for (final path in [
      'packages/liquid_glass_controls/shaders/glass.frag',
      'shaders/glass.frag',
    ]) {
      try {
        return await ui.FragmentProgram.fromAsset(path);
      } on Exception {
        continue;
      }
    }
    return null;
  }

  Widget _filtered(BuildContext context, GlassStyle style, Widget overlay) {
    final group = context
        .dependOnInheritedWidgetOfExactType<GlassBackdropScope>();
    final sigma =
        style.blur * (style.variant == GlassVariant.clear ? 0.18 : 1.0);
    if (group?.blurOnly != true &&
        style.refraction > 0 &&
        GlassTheme.rendererOf(context) != GlassRenderer.blur &&
        ui.ImageFilter.isShaderFilterSupported) {
      if (!_tried) {
        _tried = true;
        (_program ??= _load()).then((p) {
          if (mounted && p != null) {
            setState(() => _shader = p.fragmentShader());
          }
        });
      }
      final shader = _shader;
      if (shader != null) {
        shader
          ..setFloat(2, style.radius)
          ..setFloat(3, style.refraction)
          ..setFloat(4, MediaQuery.devicePixelRatioOf(context))
          ..setFloat(5, sigma * .38);
        // Some GLES drivers return an unfiltered image for a composed
        // runtime effect. Blur the clipped backdrop before sampling the lens.
        final lens = _LensBounds(
          shader: shader,
          scale: MediaQuery.devicePixelRatioOf(context),
          child: BackdropFilter(
            filter: ui.ImageFilter.shader(shader),
            child: overlay,
          ),
        );
        if (sigma < 1) return lens;
        return Stack(
          fit: StackFit.expand,
          children: [
            BackdropFilter(
              backdropGroupKey: group?.backdrop,
              filter: ui.ImageFilter.blur(
                sigmaX: sigma * .72,
                sigmaY: sigma * .72,
              ),
              child: const SizedBox.expand(),
            ),
            lens,
          ],
        );
      }
    }
    return BackdropFilter(
      backdropGroupKey: group?.backdrop,
      filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: overlay,
    );
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final opaque = GlassTheme.opaqueOf(context);
    final dark = glassDark(context);
    final clear = style.variant == GlassVariant.clear;
    final radius = BorderRadius.circular(style.radius);
    final tint = CupertinoDynamicColor.maybeResolve(style.tint, context);
    final color = dark ? const Color(0xff24242b) : const Color(0xfffafaff);
    final base = color.withValues(
      alpha: opaque
          ? 1
          : clear
          ? 0.10
          : dark
          ? 0.56
          : .54,
    );
    final wash = tint == null ? base : Color.alphaBlend(tint, base);
    final overlay = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: CupertinoColors.white.withValues(alpha: dark ? 0.25 : .54),
          width: .85,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(const Color(0x22ffffff), wash),
            wash,
            Color.alphaBlend(const Color(0x10ffffff), wash),
          ],
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: style.shadow && !opaque
            ? [
                const BoxShadow(
                  color: Color(0x1e101724),
                  blurRadius: 15,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: opaque || wash.a >= 1.0
            ? overlay
            : _filtered(context, style, overlay),
      ),
    );
  }
}

// The shader sees the physical backdrop, whereas the clip is in logical
// widget space. Bind the lens bounds after layout, immediately before paint.
class _LensBounds extends SingleChildRenderObjectWidget {
  const _LensBounds({
    required this.shader,
    required this.scale,
    required super.child,
  });
  final ui.FragmentShader shader;
  final double scale;
  @override
  _RenderLensBounds createRenderObject(BuildContext context) =>
      _RenderLensBounds(shader, scale);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLensBounds renderObject,
  ) {
    renderObject
      ..shader = shader
      ..scale = scale
      ..markNeedsPaint();
  }
}

class _RenderLensBounds extends RenderProxyBox {
  _RenderLensBounds(this.shader, this.scale);
  ui.FragmentShader shader;
  double scale;
  @override
  void paint(PaintingContext context, Offset offset) {
    final bounds = MatrixUtils.transformRect(
      getTransformTo(null),
      Offset.zero & size,
    );
    shader
      ..setFloat(6, bounds.left * scale)
      ..setFloat(7, bounds.top * scale)
      ..setFloat(8, bounds.width * scale)
      ..setFloat(9, bounds.height * scale);
    super.paint(context, offset);
  }
}
