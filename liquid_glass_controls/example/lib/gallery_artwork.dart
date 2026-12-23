import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

/// The private comparison app shares photos with SwiftUI. The pub example
/// renders its own landscape, including when run completely offline.
class GalleryArtwork extends StatelessWidget {
  const GalleryArtwork(
    this.name, {
    super.key,
    this.alignment = Alignment.center,
  });
  final String name;
  final Alignment alignment;
  static Set<String> _assets = const {};

  static Future<void> loadManifest() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    _assets = manifest.listAssets().toSet();
  }

  @override
  Widget build(BuildContext context) {
    final path = 'assets/$name.jpg';
    if (_assets.contains(path)) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        alignment: alignment,
        excludeFromSemantics: true,
        width: double.infinity,
        height: double.infinity,
      );
    }
    return RepaintBoundary(
      child: CustomPaint(
        painter: _Landscape(name),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _Landscape extends CustomPainter {
  const _Landscape(this.name);
  final String name;

  @override
  void paint(Canvas canvas, Size size) {
    final (sky, horizon, sea, ridge) = switch (name) {
      'bay_bridge' => (0xff141f49, 0xffcf83ac, 0xff576ca0, 0xff152842),
      'boston' => (0xff3a66a1, 0xffffad81, 0xffb65862, 0xff5a244a),
      'embarcadero' => (0xff164b54, 0xffa1e1ce, 0xff248594, 0xff083546),
      _ => (0xff17488e, 0xffbceaff, 0xff1889ad, 0xff05385c),
    };
    final w = size.width, h = size.height;
    final bounds = Offset.zero & size;
    final brush = Paint();
    canvas.drawRect(
      bounds,
      brush
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(sky), Color(horizon), Color(sea), Color(ridge)],
          stops: const [0, .48, .51, 1],
        ).createShader(bounds),
    );
    brush.shader = null;
    canvas.drawCircle(
      Offset(w * .70, h * .39),
      size.shortestSide * .094,
      brush..color = const Color(0xffffedc4),
    );
    for (int i = 0; i < 28; i++) {
      final y = .515 + .00046 * i * i;
      final x = .70 + math.sin(i * 4.7) * .062;
      final width = .04 + .004 * i;
      canvas.drawLine(
        Offset(w * (x - width), h * y),
        Offset(w * (x + width), h * y),
        brush
          ..color = const Color(0x55ffedc4)
          ..strokeWidth = .0018 * h,
      );
    }
    for (int i = 0; i < 4; i++) {
      final shape = Path()..moveTo(0, h);
      for (int j = 0; j <= 96; j++) {
        final x = j / 96;
        final t = i.isEven ? x : 1 - x;
        final y =
            .38 +
            .118 * i +
            t * (.24 + .05 * i) +
            .04 * math.sin(t * 11 + i) +
            .008 * math.sin(45 * t);
        shape.lineTo(x * w, y * h);
      }
      shape
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        shape,
        brush..color = Color(ridge).withValues(alpha: .32 + .2 * i),
      );
    }
  }

  @override
  bool shouldRepaint(_Landscape oldDelegate) => name != oldDelegate.name;
}
