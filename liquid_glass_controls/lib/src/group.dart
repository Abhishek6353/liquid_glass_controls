import 'package:flutter/cupertino.dart';
import 'surface.dart';
import 'theme.dart';

/// A row of equally sized live Flutter children. Collapse the row into the
/// leading child. The lens narrows between children as they move apart.
class GlassGroup extends StatelessWidget {
  const GlassGroup({
    super.key,
    required this.children,
    this.expanded = true,
    this.spacing = 8,
    this.diameter = 48,
    this.style = const GlassStyle(),
  }) : assert(children.length > 0),
       assert(spacing >= 0),
       assert(diameter > 0);
  final List<Widget> children;
  final bool expanded;
  final double spacing, diameter;
  final GlassStyle style;
  @override
  Widget build(BuildContext context) {
    final n = children.length;
    return SizedBox(
      width: diameter * n + spacing * (n - 1),
      height: diameter,
      child: LayoutBuilder(
        builder: (ctx, box) {
          final d = diameter.clamp(0.0, box.maxHeight);
          final distance = n < 2
              ? 0.0
              : ((box.maxWidth - d) / (n - 1)).clamp(0.0, diameter + spacing);
          return TweenAnimationBuilder<double>(
            duration: glassDuration(context, 335),
            curve: Curves.easeOutCubic,
            tween: Tween(end: expanded ? 1 : 0),
            builder: (ctx, t, _) {
              final step = distance * t;
              final clip = _GroupClip(n, step);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  PositionedDirectional(
                    start: 0,
                    width: d + (n - 1) * step,
                    height: d,
                    top: (box.maxHeight - d) / 2,
                    child: CustomPaint(
                      foregroundPainter: _Edge(clip),
                      child: ClipPath(
                        clipper: clip,
                        child: FlutterGlass(style: style),
                      ),
                    ),
                  ),
                  for (int i = n - 1; i >= 0; i--)
                    PositionedDirectional(
                      key: ValueKey(i),
                      start: i * step,
                      width: d,
                      height: d,
                      top: (box.maxHeight - d) / 2,
                      child: IgnorePointer(
                        ignoring: i > 0 && !expanded,
                        child: ExcludeFocus(
                          excluding: i > 0 && !expanded,
                          child: ExcludeSemantics(
                            excluding: i > 0 && !expanded,
                            child: Opacity(
                              opacity: i == 0 ? 1 : t,
                              child: children[i],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _GroupClip extends CustomClipper<Path> {
  const _GroupClip(this.count, this.step);
  final int count;
  final double step;
  @override
  Path getClip(Size size) {
    final r = size.height / 2;
    final path = Path();
    if (step < .01 || count == 1) {
      return path..addOval(Rect.fromCircle(center: Offset(r, r), radius: r));
    }
    if (step >= r * 2.84) {
      for (int i = 0; i < count; i++) {
        path.addOval(
          Rect.fromCircle(center: Offset(r + i * step, r), radius: r),
        );
      }
      return path;
    }
    // Symmetric cubic curves with horizontal tangents at the neck and poles.
    final neck = r * ((step / r - 1.0) / 1.84).clamp(0.0, 1.0);
    final a = step * .29;
    final b = step * .11;
    path.moveTo(r, 0);
    for (int i = 0; i < count - 1; i++) {
      final x = r + i * step, mid = x + step / 2;
      path.cubicTo(x + a, 0, mid - b, neck, mid, neck);
      path.cubicTo(mid + b, neck, x + step - a, 0, x + step, 0);
    }
    path.arcToPoint(
      Offset(size.width - r, size.height),
      radius: Radius.circular(r),
    );
    for (int i = count - 1; i > 0; i--) {
      final x = r + i * step, mid = x - step / 2;
      path.cubicTo(x - a, 2 * r, mid + b, 2 * r - neck, mid, 2 * r - neck);
      path.cubicTo(mid - b, 2 * r - neck, x - step + a, 2 * r, x - step, 2 * r);
    }
    return path
      ..arcToPoint(Offset(r, 0), radius: Radius.circular(r))
      ..close();
  }

  @override
  bool shouldReclip(_GroupClip old) => count != old.count || step != old.step;
}

class _Edge extends CustomPainter {
  const _Edge(this.clip);
  final _GroupClip clip;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    clip.getClip(size),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85
      ..color = const Color(0x78ffffff),
  );
  @override
  bool shouldRepaint(_Edge old) => clip.shouldReclip(old.clip);
}
