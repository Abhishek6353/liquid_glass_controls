// Run with flutter run --profile -t tool/profile_gallery.dart --dart-define=MOTION=true
// Collect Flutter build and raster timings, without uploading any measurements.
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_controls_example/main.dart' as gallery;

Future<void> main() async {
  if (!const bool.fromEnvironment('MOTION')) {
    throw ArgumentError('Start with --dart-define=MOTION=true');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final binding = SchedulerBinding.instance;
  final frames = <ui.FrameTiming>[];
  final rate = ui.PlatformDispatcher.instance.views.first.display.refreshRate;
  final budget = 1000000 / rate;
  void collect(List<ui.FrameTiming> batch) => frames.addAll(batch);
  binding.addTimingsCallback(collect);
  await gallery.main();
  await WidgetsBinding.instance.endOfFrame;
  await Future<void>.delayed(const Duration(seconds: 9));
  // Partition by frame timestamps. Timings arrive in batches in profile mode.
  frames.clear();
  await Future<void>.delayed(const Duration(seconds: 17));
  binding.removeTimingsCallback(collect);
  int time(ui.FrameTiming f) =>
      f.timestampInMicroseconds(ui.FramePhase.vsyncStart);
  if (frames.isEmpty || time(frames.last) - time(frames.first) < 15000000) {
    debugPrint('GLASS_PROFILE incomplete');
    return;
  }
  final start = time(frames.first);
  String p95(List<int> values) {
    values.sort();
    return (values[(values.length * .95).ceil() - 1] / 1000).toStringAsFixed(2);
  }

  for (int window = 0; window < 3; window++) {
    final batch = frames
        .where((f) => (time(f) - start) ~/ 5000000 == window)
        .toList();
    if (batch.isEmpty) {
      debugPrint('GLASS_PROFILE incomplete window $window');
      continue;
    }
    final builds = [for (final f in batch) f.buildDuration.inMicroseconds];
    final rasters = [for (final f in batch) f.rasterDuration.inMicroseconds];
    final slow = [
      for (int i = 0; i < batch.length; i++)
        if (math.max(builds[i], rasters[i]) > budget) i,
    ].length;
    debugPrint(
      'GLASS_PROFILE sample=${window + 1} hz=$rate frames=${batch.length} '
      'buildP95ms=${p95(builds)} rasterP95ms=${p95(rasters)} overBudget=$slow '
      'shaderSupport=${ui.ImageFilter.isShaderFilterSupported} mode=${const int.fromEnvironment("MODE")} profile=$kProfileMode',
    );
  }
}
