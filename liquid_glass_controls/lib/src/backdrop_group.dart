import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'theme.dart';

/// Shares one backdrop between non-overlapping glass surfaces in a scene.
///
/// Keep surfaces that overlap outside the same group. In automatic mode on
/// Android, sustained slow raster frames can switch the group to shared blur.
/// Set [adaptive] to false to keep refraction, or select GlassRenderer.flutter.
class GlassBackdropGroup extends StatefulWidget {
  const GlassBackdropGroup({
    super.key,
    required this.child,
    this.enabled = true,
    this.adaptive = true,
  });
  final Widget child;
  final bool enabled;
  final bool adaptive;

  @override
  State<GlassBackdropGroup> createState() => _GlassBackdropGroupState();
}

// Ignore isolated compilation spikes, low frame counts and slow Dart builds.
// Only consecutive animation frames count toward a downgrade.
class GlassFrameBudget {
  int _count = 0;
  int _slow = 0;
  int? _last;
  bool record(int timestamp, int rasterMicros, double refreshRate) {
    if (_last != null && timestamp - _last! > 250000) reset();
    _last = timestamp;
    if (rasterMicros > 1.5e6 / refreshRate) _slow++;
    if (++_count < 24) return false;
    final downgrade = _slow >= 18;
    reset();
    return downgrade;
  }

  void reset() {
    _last = null;
    _count = _slow = 0;
  }
}

class _GlassBackdropGroupState extends State<GlassBackdropGroup> {
  final _key = BackdropKey();
  final _budget = GlassFrameBudget();
  bool _limited = false;
  bool _listening = false;
  double _refreshRate = 60;

  void _listen(bool enabled) {
    if (enabled == _listening) return;
    _listening = enabled;
    _budget.reset();
    if (enabled) {
      SchedulerBinding.instance.addTimingsCallback(_check);
    } else {
      SchedulerBinding.instance.removeTimingsCallback(_check);
    }
  }

  void _check(List<ui.FrameTiming> frames) {
    if (!mounted || !_listening) return;
    for (final f in frames) {
      if (_budget.record(
        f.timestampInMicroseconds(ui.FramePhase.vsyncStart),
        f.rasterDuration.inMicroseconds,
        _refreshRate,
      )) {
        _listen(false);
        setState(() => _limited = true);
        return;
      }
    }
  }

  @override
  void dispose() {
    _listen(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final automatic =
        widget.enabled &&
        widget.adaptive &&
        defaultTargetPlatform == TargetPlatform.android &&
        GlassTheme.rendererOf(context) == GlassRenderer.automatic &&
        !GlassTheme.opaqueOf(context) &&
        ui.ImageFilter.isShaderFilterSupported;
    _refreshRate = View.of(context).display.refreshRate;
    _listen(!kDebugMode && automatic && !_limited);
    return GlassBackdropScope(
      backdrop: widget.enabled ? _key : null,
      blurOnly: automatic && _limited,
      child: widget.child,
    );
  }
}

class GlassBackdropScope extends InheritedWidget {
  const GlassBackdropScope({
    super.key,
    required this.backdrop,
    required this.blurOnly,
    required super.child,
  });
  final BackdropKey? backdrop;
  final bool blurOnly;
  @override
  bool updateShouldNotify(GlassBackdropScope oldWidget) =>
      backdrop != oldWidget.backdrop || blurOnly != oldWidget.blurOnly;
}
