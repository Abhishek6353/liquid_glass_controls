import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'theme.dart';

/// Observes the pointer without claiming a gesture or changing the hit area.
/// The same expansion and contraction curves are used by the switch thumb.
class LiquidPress extends StatefulWidget {
  const LiquidPress({
    super.key,
    required this.child,
    required this.builder,
    this.enabled = true,
    this.tracking = false,
    this.accept,
  });
  final Widget child;
  final Widget Function(BuildContext, double, Alignment, Widget) builder;
  final bool enabled, tracking;
  final bool Function(Offset, Size)? accept;
  @override
  State<LiquidPress> createState() => _LiquidPressState();
}

class _LiquidPressState extends State<LiquidPress>
    with SingleTickerProviderStateMixin {
  late final _pressure = AnimationController(vsync: this, upperBound: 1.065);
  int? _pointer;
  Alignment _light = Alignment.center;
  Offset _start = Offset.zero;

  @override
  void didUpdateWidget(LiquidPress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && oldWidget.enabled) {
      _pointer = null;
      _pressure.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pressure.value = _pointer == null ? 0 : 1;
    }
  }

  void _locate(Offset point, Size size) {
    _light = Alignment(
      (2 * point.dx / size.width - 1).clamp(-1, 1),
      (2 * point.dy / size.height - 1).clamp(-1, 1),
    );
  }

  void _down(PointerDownEvent e) {
    if (_pointer != null) return;
    final size = context.size!;
    if (size.isEmpty || widget.accept?.call(e.localPosition, size) == false) {
      return;
    }
    _pointer = e.pointer;
    _start = e.localPosition;
    _locate(_start, size);
    _pressure.animateTo(
      1,
      duration: glassDuration(context, 185),
      curve: Curves.easeOutBack,
    );
  }

  void _move(PointerMoveEvent e) {
    if (_pointer != e.pointer) return;
    final size = context.size!;
    final p = e.localPosition;
    if (!widget.tracking &&
        (!(Offset.zero & size).inflate(8).contains(p) ||
            (p.dy - _start.dy).abs() > 18)) {
      _end(e, canceled: true);
      return;
    }
    if (!size.isEmpty) setState(() => _locate(p, size));
  }

  void _end(PointerEvent e, {bool canceled = false}) {
    if (_pointer != e.pointer) return;
    _pointer = null;
    final quick = !canceled && _pressure.value < .56;
    // A tap may have completed between two rendered frames.
    if (quick) _pressure.value = .56;
    _pressure.animateBack(
      0,
      duration: glassDuration(
        context,
        canceled
            ? 155
            : quick
            ? 300
            : 260,
      ),
      curve: Interval(quick ? .22 : 0, 1, curve: const Cubic(.24, .06, .19, 1)),
    );
  }

  @override
  void dispose() {
    _pressure.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: widget.enabled ? _down : null,
    onPointerMove: _move,
    onPointerUp: _end,
    onPointerCancel: (e) => _end(e, canceled: true),
    child: AnimatedBuilder(
      animation: _pressure,
      child: widget.child,
      builder: (context, child) =>
          widget.builder(context, _pressure.value, _light, child!),
    ),
  );
}

/// Only the nearest interactive surface samples the local touch.
class LiquidLight extends InheritedWidget {
  const LiquidLight({
    super.key,
    required this.pressure,
    required this.light,
    required super.child,
  });
  final double pressure;
  final Alignment light;
  static LiquidLight? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LiquidLight>();
  @override
  bool updateShouldNotify(LiquidLight oldWidget) =>
      pressure != oldWidget.pressure ||
      (pressure > 0 && light != oldWidget.light);
}

class GlassResponse extends StatelessWidget {
  const GlassResponse({
    super.key,
    required this.child,
    this.radius = 1000,
    this.enabled = true,
    this.stable = false,
  });
  final Widget child;
  final double radius;
  final bool enabled, stable;
  @override
  Widget build(BuildContext context) => LiquidPress(
    enabled: enabled,
    builder: (context, pressure, light, child) {
      final move = !stable && !MediaQuery.disableAnimationsOf(context);
      final t = move ? pressure : 0.0;
      return LiquidLight(
        pressure: pressure,
        light: light,
        child: Transform.translate(
          transformHitTests: false,
          offset: Offset(light.x * 3, light.y * 1.7) * t,
          child: Transform.scale(
            transformHitTests: false,
            scaleX: 1 + (.038 + .022 * light.x.abs()) * t,
            scaleY: 1 + (.105 - .038 * light.x.abs()) * t,
            child: LiquidRim(
              pressure: pressure,
              light: light,
              radius: radius,
              child: child,
            ),
          ),
        ),
      );
    },
    child: child,
  );
}

/// A narrow spectral edge and moving highlight, including on devices without
/// backdrop shader support. No extra backdrop read or saveLayer is needed.
class LiquidRim extends StatelessWidget {
  const LiquidRim({
    super.key,
    required this.pressure,
    required this.light,
    required this.child,
    this.radius = 1000,
  });
  final double pressure, radius;
  final Alignment light;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: pressure <= 0
        ? null
        : _Rim(
            pressure.clamp(0, 1),
            light,
            radius,
            GlassTheme.opaqueOf(context),
            glassDark(context),
          ),
    child: child,
  );
}

class _Rim extends CustomPainter {
  const _Rim(this.amount, this.light, this.radius, this.solid, this.dark);
  final double amount, radius;
  final Alignment light;
  final bool solid, dark;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 5) return;
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.min(radius, size.shortestSide / 2)),
    );
    final paint = Paint();
    if (solid) {
      canvas.drawRRect(
        shape.deflate(1),
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = (dark ? CupertinoColors.white : CupertinoColors.black)
              .withValues(alpha: .58 * amount),
      );
      return;
    }
    final focus = light.alongSize(size);
    final a = amount;
    canvas.drawRRect(
      shape,
      paint
        ..shader = RadialGradient(
          center: Alignment(light.x, light.y * .62 - .36),
          radius: 1.25,
          colors: [
            Color.fromRGBO(255, 255, 255, .24 * a),
            Color.fromRGBO(206, 231, 255, .08 * a),
            Color.fromRGBO(92, 142, 185, .075 * a),
          ],
        ).createShader(rect),
    );
    final start = Offset(focus.dx * .58, 0);
    final end = Offset(
      start.dx + size.height * (.45 - light.x * .28),
      size.height,
    );
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.fromRGBO(34, 53, 90, .18 * a),
          Color.fromRGBO(112, 170, 222, .03 * a),
          Color.fromRGBO(252, 255, 255, .33 * a),
        ],
      ).createShader(rect);
    canvas.drawRRect(shape.deflate(1.8), paint);
    paint
      ..strokeWidth = 1.25
      ..shader = LinearGradient(
        begin: Alignment(start.dx * 2 / size.width - 1, -1),
        end: Alignment(end.dx * 2 / size.width - 1, 1),
        colors: [
          Color.fromRGBO(255, 255, 255, .99 * a),
          Color.fromRGBO(255, 220, 161, .66 * a),
          Color.fromRGBO(76, 109, 152, .22 * a),
          Color.fromRGBO(166, 226, 255, .82 * a),
          Color.fromRGBO(255, 255, 255, .96 * a),
        ],
        stops: const [0, .1, .46, .87, 1],
      ).createShader(rect);
    canvas.drawRRect(shape.deflate(.63), paint);
  }

  @override
  bool shouldRepaint(_Rim old) =>
      old.amount != amount ||
      old.light != light ||
      old.radius != radius ||
      old.solid != solid ||
      old.dark != dark;
}
