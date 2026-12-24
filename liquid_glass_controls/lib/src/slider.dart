import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'platform.dart';
import 'theme.dart';
import 'liquid.dart';

class GlassSlider extends StatelessWidget {
  const GlassSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.onChangeStart,
    this.onChangeEnd,
    this.semanticLabel,
    this.activeColor,
  }) : assert(max > min),
       assert(value >= min && value <= max),
       assert(divisions == null || divisions > 0);
  final double value, min, max;
  final int? divisions;
  final ValueChanged<double>? onChanged, onChangeStart, onChangeEnd;
  final Color? activeColor;
  final String? semanticLabel;
  double quantize(double v) {
    final fraction = (v.clamp(min, max) - min) / (max - min);
    return divisions == null
        ? v.clamp(min, max)
        : min + (fraction * divisions!).round() / divisions! * (max - min);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: AdaptiveControl(
      kind: 'slider',
      eager: onChanged != null,
      data: {
        'value': value,
        'min': min,
        'max': max,
        'divisions': divisions,
        'enabled': onChanged != null,
        'label': semanticLabel,
        'tint': CupertinoDynamicColor.maybeResolve(
          activeColor,
          context,
        )?.toARGB32(),
      },
      onEvent: (e, v) {
        if (v is! num || onChanged == null) return;
        final next = quantize(v.toDouble());
        switch (e) {
          case 'change':
            if (next != value) onChanged?.call(next);
          case 'begin':
            onChangeStart?.call(next);
          case 'end':
            onChangeEnd?.call(next);
        }
      },
      fallback: _SliderFace(control: this),
    ),
  );
}

class _SliderFace extends StatefulWidget {
  const _SliderFace({required this.control});
  final GlassSlider control;
  @override
  State<_SliderFace> createState() => _SliderFaceState();
}

class _SliderFaceState extends State<_SliderFace> {
  GlassSlider get c => widget.control;
  double? pending;

  bool get enabled => c.onChanged != null;
  @override
  void didUpdateWidget(_SliderFace old) {
    super.didUpdateWidget(old);
    if (!enabled ||
        c.min != old.control.min ||
        c.max != old.control.max ||
        c.divisions != old.control.divisions) {
      pending = null;
    } else if (c.value != old.control.value && pending != null) {
      pending = c.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final accent =
        CupertinoDynamicColor.maybeResolve(c.activeColor, context) ??
        GlassTheme.accentOf(context);
    final step = (c.max - c.min) / (c.divisions ?? 20);
    final track = CupertinoColors.systemGrey4.resolveFrom(context);
    final current = pending ?? c.value;
    final fraction = (current - c.min) / (c.max - c.min);
    void adjust(double delta) {
      final next = c.quantize(c.value + delta);
      if (next != c.value) c.onChanged?.call(next);
    }

    String percentage(double v) =>
        '${(100 * (v - c.min) / (c.max - c.min)).round()}%';
    return Semantics(
      slider: true,
      label: c.semanticLabel,
      enabled: enabled,
      value: '${(100 * fraction).round()}%',
      increasedValue: enabled ? percentage(c.quantize(current + step)) : null,
      decreasedValue: enabled ? percentage(c.quantize(current - step)) : null,
      onIncrease: enabled ? () => adjust(step) : null,
      onDecrease: enabled ? () => adjust(-step) : null,
      child: Opacity(
        opacity: enabled ? 1 : .47,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth;
            final travel = (width - 36).clamp(1.0, double.infinity);

            void move(double x) {
              if (pending == null) return;
              final ratio = ((rtl ? width - x : x) - 18) / travel;
              final next = c.quantize(c.min + ratio * (c.max - c.min));
              if (next != pending) {
                setState(() => pending = next);
                c.onChanged?.call(next);
              }
            }

            void start(double x) {
              if (pending != null) return;
              setState(() => pending = c.value);
              c.onChangeStart?.call(c.value);
              move(x);
            }

            void finish() {
              final last = pending;
              if (last == null) return;
              setState(() {
                pending = null;
              });
              c.onChangeEnd?.call(last);
            }

            void cancel() {
              if (pending != null) {
                setState(() {
                  pending = null;
                });
              }
            }

            return Listener(
              onPointerCancel: (_) => cancel(),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                dragStartBehavior: DragStartBehavior.down,

                onTapUp: enabled
                    ? (d) {
                        start(d.localPosition.dx);
                        finish();
                      }
                    : null,
                onTapCancel: enabled ? cancel : null,
                onHorizontalDragStart: enabled
                    ? (d) => start(d.localPosition.dx)
                    : null,
                onHorizontalDragUpdate: enabled
                    ? (d) => move(d.localPosition.dx)
                    : null,
                onHorizontalDragEnd: enabled ? (_) => finish() : null,
                onHorizontalDragCancel: enabled ? cancel : null,
                child: LiquidPress(
                  enabled: enabled,
                  tracking: true,
                  child: const SizedBox.expand(),
                  builder: (context, pressure, light, _) =>
                      TweenAnimationBuilder<double>(
                        duration: pending != null
                            ? Duration.zero
                            : glassDuration(context, 205),
                        curve: const Cubic(.2, .05, .22, 1),
                        tween: Tween(end: fraction),
                        builder: (context, position, _) {
                          final dx = position * travel;
                          final x = rtl ? width - dx - 18 : dx + 18;
                          return Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: 1,
                                right: 1,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: ColoredBox(
                                    color: track,
                                    child: Align(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: SizedBox(
                                        width: 17 + dx,
                                        height: 7,
                                        child: ColoredBox(color: accent),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: x - 32,
                                width: 64,
                                height: 48,
                                child: _Thumb(
                                  press: pressure,
                                  rtl: rtl,
                                  active: accent,
                                  inactive: track,
                                  left: 1 - x,
                                  right: width - 1 - x,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Thumb extends StatefulWidget {
  const _Thumb({
    required this.press,
    required this.rtl,
    required this.active,
    required this.inactive,
    required this.left,
    required this.right,
  });
  final double press, left, right;
  final bool rtl;
  final Color active, inactive;
  @override
  State<_Thumb> createState() => _ThumbState();
}

class _ThumbState extends State<_Thumb> {
  static Future<ui.FragmentProgram?>? _program;
  ui.FragmentShader? _shader;
  static Future<ui.FragmentProgram?> _load() async {
    for (final path in [
      'packages/liquid_glass_controls/shaders/slider.frag',
      'shaders/slider.frag',
    ]) {
      try {
        return await ui.FragmentProgram.fromAsset(path);
      } on Exception {
        continue;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    (_program ??= _load()).then((program) {
      if (mounted && program != null) {
        setState(() => _shader = program.fragmentShader());
      }
    });
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final solid =
        GlassTheme.opaqueOf(context) ||
        GlassTheme.rendererOf(context) == GlassRenderer.blur;
    final t = MediaQuery.disableAnimationsOf(context) ? 0.0 : widget.press;
    final shader = solid ? null : _shader;
    return Center(
      child: SizedBox(
        width: 36 + 21 * t,
        height: 24 + 14 * t,
        child: LiquidRim(
          pressure: widget.press,
          light: Alignment.center,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              color: shader == null
                  ? CupertinoColors.white.withValues(
                      alpha: solid ? 1 : 1 - .68 * t,
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: const Color(0x26071322),
                  offset: Offset(0, 1 + t),
                  blurRadius: 4 + 4 * t,
                  blurStyle: BlurStyle.outer,
                ),
              ],
            ),
            child: shader == null
                ? null
                : CustomPaint(
                    painter: _ThumbPainter(
                      shader,
                      widget,
                      t,
                      glassDark(context),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  const _ThumbPainter(this.shader, this.thumb, this.press, this.dark);
  final ui.FragmentShader shader;
  final _Thumb thumb;
  final double press;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final a = thumb.active, b = thumb.inactive;
    shader
      ..setFloat(0, size.width / 2)
      ..setFloat(1, size.height / 2)
      ..setFloat(2, press)
      ..setFloat(3, thumb.rtl ? -1 : 1)
      ..setFloat(4, dark ? 1 : 0)
      ..setFloat(5, a.r)
      ..setFloat(6, a.g)
      ..setFloat(7, a.b)
      ..setFloat(8, a.a)
      ..setFloat(9, b.r)
      ..setFloat(10, b.g)
      ..setFloat(11, b.b)
      ..setFloat(12, b.a)
      ..setFloat(13, thumb.left)
      ..setFloat(14, thumb.right);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_ThumbPainter old) =>
      old.shader != shader ||
      old.press != press ||
      old.dark != dark ||
      old.thumb.active != thumb.active ||
      old.thumb.inactive != thumb.inactive ||
      old.thumb.rtl != thumb.rtl ||
      old.thumb.left != thumb.left ||
      old.thumb.right != thumb.right;
}
