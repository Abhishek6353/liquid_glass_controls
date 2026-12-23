import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'platform.dart';
import 'theme.dart';
import 'surface.dart';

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
  bool held = false;
  bool get enabled => c.onChanged != null;
  @override
  void didUpdateWidget(_SliderFace old) {
    super.didUpdateWidget(old);
    if (!enabled ||
        c.min != old.control.min ||
        c.max != old.control.max ||
        c.divisions != old.control.divisions) {
      held = false;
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
            final down = held || pending != null;
            final duration = glassDuration(context, 170);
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
                held = false;
              });
              c.onChangeEnd?.call(last);
            }

            void cancel() {
              if (pending != null || held) {
                setState(() {
                  pending = null;
                  held = false;
                });
              }
            }

            return Listener(
              onPointerCancel: (_) => cancel(),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                dragStartBehavior: DragStartBehavior.down,
                onTapDown: enabled ? (_) => setState(() => held = true) : null,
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
                child: Stack(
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
                            alignment: AlignmentDirectional.centerStart,
                            child: SizedBox(
                              width: 17 + fraction * travel,
                              height: 7,
                              child: ColoredBox(color: accent),
                            ),
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: fraction * travel - 10,
                      width: 56,
                      height: 44,
                      child: Center(
                        child: AnimatedContainer(
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          width: down ? 52 : 36,
                          height: down ? 36 : 24,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: down
                                ? const Color(0x00ffffff)
                                : CupertinoColors.white,
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x24000000),
                                offset: Offset(0, 2),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: down
                              ? const FlutterGlass(
                                  style: GlassStyle(
                                    radius: 24,
                                    variant: GlassVariant.clear,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
