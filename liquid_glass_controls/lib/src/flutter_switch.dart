import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The Dart renderer, kept separate from platform view registration.
class FlutterSwitch extends StatefulWidget {
  const FlutterSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.simplified,
    required this.dark,
    required this.rtl,
    required this.activeColor,
    required this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool dark;
  final bool simplified;
  final bool rtl;
  final Color activeColor;
  final String? semanticLabel;

  @override
  State<FlutterSwitch> createState() => _FlutterSwitchState();
}

class _FlutterSwitchState extends State<FlutterSwitch>
    with TickerProviderStateMixin {
  static Future<ui.FragmentProgram?>? _program;
  ui.FragmentShader? _shader;
  late final _position = AnimationController(vsync: this, value: _target);
  late final _color = AnimationController(vsync: this, value: _target);
  late final _press = AnimationController(vsync: this, upperBound: 1.065);
  late final _animation = Listenable.merge([_position, _color, _press]);
  double? _dragStart;
  double _distance = 0;
  bool _focused = false;
  bool get _enabled => widget.onChanged != null;
  double get _target => widget.value ? 1 : 0;

  static Future<ui.FragmentProgram?> _load() async {
    try {
      return await ui.FragmentProgram.fromAsset(
        'packages/liquid_glass_controls/shaders/switch.frag',
      );
    } catch (error) {
      // Flutter's own package tests bundle shaders without the package prefix.
      if (error.toString().contains('not found')) {
        try {
          return await ui.FragmentProgram.fromAsset('shaders/switch.frag');
        } catch (_) {
          // The canvas renderer also works without shader assets.
        }
      }
      debugPrint('GlassSwitch using canvas fallback: $error');
      return null;
    }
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
  void didUpdateWidget(FlutterSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled ||
        oldWidget.value != widget.value ||
        oldWidget.rtl != widget.rtl) {
      _dragStart = null;
      _settle();
    }
  }

  void _animate(
    AnimationController controller,
    double to,
    int millis, [
    Curve curve = Curves.easeOutCubic,
  ]) {
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.value = to;
    } else {
      controller.animateTo(
        to,
        duration: Duration(milliseconds: millis),
        curve: curve,
      );
    }
  }

  void _settle({bool tap = false}) {
    _animate(_position, _target, 205, const Cubic(.2, .05, .22, 1));
    _animate(_color, _target, 325, const Cubic(.28, 0, .24, 1));
    if (MediaQuery.disableAnimationsOf(context)) {
      _press.value = 0;
    } else if (tap || _press.status != AnimationStatus.reverse) {
      // On a tap the lens crosses the track before it contracts. A drag
      // already positioned the lens, so it can contract immediately.
      _press.animateBack(
        0,
        duration: Duration(milliseconds: tap ? 375 : 260),
        curve: Interval(tap ? .31 : 0, 1, curve: const Cubic(.24, .06, .19, 1)),
      );
    }
  }

  void _down() {
    _animate(_press, 1, 185, Curves.easeOutBack);
  }

  void _request(bool next) {
    final tap = _dragStart == null && !_press.isDismissed;
    _dragStart = null;
    if (next != widget.value) widget.onChanged?.call(next);
    // A controlled switch returns to the parent value even if it vetoes the change.
    if (mounted) _settle(tap: tap);
  }

  void _start(DragStartDetails details) {
    _dragStart = _position.value;
    _distance = 0;
    _down();
  }

  void _move(DragUpdateDetails details) {
    if (_dragStart == null) return;
    _distance += details.primaryDelta! * (widget.rtl ? -1 : 1);
    _position.value = (_dragStart! + _distance / 22).clamp(0, 1);
    // The native control holds its track color until release.
  }

  void _finish(DragEndDetails details) {
    if (_dragStart == null) return;
    _request(_position.value >= .5);
  }

  void _cancel() {
    _dragStart = null;
    _settle();
  }

  @override
  void dispose() {
    _position.dispose();
    _color.dispose();
    _press.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void toggle() => _request(!widget.value);
    final opaque = widget.simplified || MediaQuery.highContrastOf(context);
    return Semantics(
      label: widget.semanticLabel,
      toggled: widget.value,
      enabled: _enabled,
      onTap: _enabled ? toggle : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => toggle(),
          ),
        },
        child: Listener(
          // An accepted drag can receive onEnd for a pointer cancellation.
          // Revert before the gesture recognizer can commit that event.
          onPointerCancel: _enabled ? (_) => _cancel() : null,
          onPointerDown: _enabled ? (_) => _down() : null,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              gestureSettings: const DeviceGestureSettings(touchSlop: 3),
            ),
            child: GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onTapCancel: _enabled ? _cancel : null,
              onTap: _enabled ? toggle : null,
              onHorizontalDragStart: _enabled ? _start : null,
              onHorizontalDragUpdate: _enabled ? _move : null,
              onHorizontalDragEnd: _enabled ? _finish : null,
              // Vertical scrolling can win before the tap recognizer starts.
              onHorizontalDragCancel: _enabled ? _cancel : null,
              child: Opacity(
                opacity: _enabled ? 1 : .48,
                child: CustomPaint(
                  painter: _SwitchPainter(
                    _animation,
                    _position,
                    _color,
                    _press,
                    shader: opaque ? null : _shader,
                    dark: widget.dark,
                    active: widget.activeColor,
                    rtl: widget.rtl,
                    focused: _focused,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  _SwitchPainter(
    Listenable animation,
    this.position,
    this.color,
    this.press, {
    required this.shader,
    required this.dark,
    required this.active,
    required this.rtl,
    required this.focused,
  }) : super(repaint: animation);
  final Animation<double> position, color, press;
  final ui.FragmentShader? shader;
  final bool dark, rtl, focused;
  final Color active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final x = (position.value - .5) * (rtl ? -22 : 22);
    final t = press.value;
    final track = Color.lerp(
      dark ? const Color(0xff59595e) : const Color(0xffc7c7cc),
      active,
      color.value,
    )!;
    final paint = Paint();
    RRect pill(Offset at, double w, double h) => RRect.fromRectAndRadius(
      Rect.fromCenter(center: at, width: w, height: h),
      Radius.circular(h / 2),
    );
    if (focused) {
      canvas.drawRRect(
        pill(center, 70, 35),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xff007aff),
      );
    }
    final glass = shader;
    if (glass != null) {
      glass
        ..setFloat(0, center.dx)
        ..setFloat(1, center.dy)
        ..setFloat(2, x)
        ..setFloat(3, t)
        ..setFloat(4, track.r)
        ..setFloat(5, track.g)
        ..setFloat(6, track.b)
        ..setFloat(7, track.a)
        ..setFloat(8, dark ? 1 : 0);
      canvas.drawRect(Offset.zero & size, paint..shader = glass);
      return;
    }
    canvas.drawRRect(pill(center, 63, 28), paint..color = track);
    final thumb = pill(center.translate(x, 0), 37 + 3 * t, 24);
    canvas.drawRRect(
      thumb.shift(const Offset(0, .65)),
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1)
        ..color = const Color(0x15000000),
    );
    canvas.drawRRect(thumb, paint..color = const Color(0xffffffff));
  }

  @override
  bool shouldRepaint(_SwitchPainter old) =>
      shader != old.shader ||
      dark != old.dark ||
      rtl != old.rtl ||
      focused != old.focused ||
      active != old.active;
}
