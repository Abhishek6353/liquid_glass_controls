import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'liquid.dart';
import 'theme.dart';

/// A sliding selection lens. The parent remains authoritative even if it
/// declines a selection. Children own taps, keyboard and accessibility.
class LiquidSelection extends StatefulWidget {
  const LiquidSelection({
    super.key,
    required this.index,
    required this.enabled,
    required this.onSelect,
    required this.children,
    this.segmented = false,
  });
  final int index;
  final List<bool> enabled;
  final ValueChanged<int> onSelect;
  final List<Widget> children;
  final bool segmented;
  @override
  State<LiquidSelection> createState() => _LiquidSelectionState();
}

class _LiquidSelectionState extends State<LiquidSelection> {
  double? _preview;
  bool _dragging = false;

  @override
  void didUpdateWidget(LiquidSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.children.length != oldWidget.children.length ||
        !widget.enabled.any((v) => v)) {
      _dragging = false;
      _preview = null;
    }
  }

  void _cancel() {
    if (_preview == null) return;
    setState(() {
      _preview = null;
      _dragging = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dark = glassDark(context);
    final opaque = GlassTheme.opaqueOf(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final n = widget.children.length;
    final segment = widget.segmented;
    final radius = segment ? 15.0 : 1000.0;
    final rest = segment
        ? (dark ? const Color(0xff616166) : CupertinoColors.white)
        : (dark ? const Color(0x30ffffff) : const Color(0x16000000));
    final enabled = widget.enabled.any((v) => v);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth / n;
        double slot(double x) =>
            ((rtl ? box.maxWidth - x : x) / w - .5).clamp(0.0, n - 1.0);
        bool accepts(Offset p, Size size) =>
            w > 0 && widget.enabled[slot(p.dx).round()];
        return GestureDetector(
          excludeFromSemantics: true,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: !enabled
              ? null
              : (d) {
                  if (!accepts(d.localPosition, box.biggest)) return;
                  setState(() {
                    _dragging = true;
                    _preview = slot(d.localPosition.dx);
                  });
                },
          onHorizontalDragUpdate: !enabled
              ? null
              : (d) {
                  if (!_dragging) return;
                  setState(() => _preview = slot(d.localPosition.dx));
                },
          onHorizontalDragEnd: !enabled
              ? null
              : (_) {
                  if (!_dragging) return;
                  final i = _preview!.round();
                  _cancel();
                  if (widget.enabled[i]) widget.onSelect(i);
                },
          onHorizontalDragCancel: _cancel,
          child: Listener(
            onPointerDown: (e) {
              if (_preview == null && accepts(e.localPosition, box.biggest)) {
                setState(
                  () => _preview = slot(e.localPosition.dx).roundToDouble(),
                );
              }
            },
            onPointerUp: (_) {
              if (!_dragging) _cancel();
            },
            onPointerCancel: (_) => _cancel(),
            child: LiquidPress(
              enabled: enabled,
              accept: accepts,
              tracking: true,
              child: Row(children: widget.children),
              builder: (context, pressure, point, row) {
                final t = reduced ? 0.0 : pressure;
                final x = _preview ?? widget.index.toDouble();
                final fill = opaque
                    ? rest
                    : Color.lerp(
                        rest,
                        dark
                            ? const Color(0x40699aca)
                            : const Color(0x47599ce3),
                        pressure.clamp(0, 1),
                      )!;
                return Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    AnimatedPositionedDirectional(
                      start: x * w,
                      width: w,
                      top: 0,
                      bottom: 0,
                      duration: _dragging
                          ? Duration.zero
                          : glassDuration(context, 205),
                      curve: const Cubic(.2, .05, .22, 1),
                      child: IgnorePointer(
                        child: Transform.scale(
                          scaleX: 1 + .074 * t,
                          scaleY: 1 + .18 * t,
                          child: LiquidRim(
                            pressure: pressure,
                            light: point,
                            radius: radius,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: fill,
                                borderRadius: BorderRadius.circular(radius),
                                boxShadow: opaque || (!segment && t == 0)
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: Color.fromRGBO(
                                            15,
                                            40,
                                            80,
                                            segment ? .15 : .12 * t,
                                          ),
                                          blurRadius: 4 + 8 * t,
                                          offset: Offset(0, 1 + 2 * t),
                                        ),
                                      ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    row,
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
