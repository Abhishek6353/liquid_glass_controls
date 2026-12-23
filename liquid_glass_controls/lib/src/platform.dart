import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'theme.dart';

const glassChannel = MethodChannel('liquid_glass_controls');

class GlassCapabilities {
  static Future<bool>? _request;
  static bool? _supported;
  static bool get available => _supported == true;
  static Future<bool> probe() => _request ??= _load();
  static Future<bool> _load() async {
    try {
      return _supported =
          await glassChannel.invokeMethod<bool>('supportsGlass') ?? false;
    } on MissingPluginException {
      return _supported = false;
    } on PlatformException {
      return _supported = false;
    }
  }

  static bool candidate(BuildContext context) =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS &&
      GlassTheme.rendererOf(context) == GlassRenderer.automatic &&
      !(GlassTheme.maybeOf(context)?.reduceTransparency ?? false);
}

typedef NativeEvent = void Function(String event, Object? value);

/// Keeps the Flutter subtree alive while the one-time availability check runs.
class AdaptiveControl extends StatefulWidget {
  const AdaptiveControl({
    super.key,
    required this.kind,
    required this.data,
    required this.fallback,
    this.onEvent,
    this.passive = false,
    this.eager = false,
    this.native = true,
  });
  final String kind;
  final Map<String, Object?> data;
  final Widget fallback;
  final NativeEvent? onEvent;
  final bool native, passive, eager;
  @override
  State<AdaptiveControl> createState() => _AdaptiveControlState();
}

class _AdaptiveControlState extends State<AdaptiveControl> {
  bool _probed = false;
  @override
  Widget build(BuildContext context) {
    if (!widget.native || !GlassCapabilities.candidate(context)) {
      return widget.fallback;
    }
    if (!_probed && !GlassCapabilities.available) {
      _probed = true;
      GlassCapabilities.probe().then((ok) {
        if (ok && mounted) setState(() {});
      });
    }
    if (!GlassCapabilities.available) return widget.fallback;
    final config = <String, Object?>{
      'kind': widget.kind,
      'dark': glassDark(context),
      'rtl': Directionality.of(context) == TextDirection.rtl,
      'accent': GlassTheme.accentOf(context).toARGB32(),
      ...widget.data,
    };
    final view = _PlatformControl(
      key: ValueKey(widget.kind),
      config: config,
      onEvent: widget.onEvent,
      eager: widget.eager,
    );
    return widget.passive
        ? IgnorePointer(child: ExcludeSemantics(child: view))
        : view;
  }
}

bool _same(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    return a.length == b.length &&
        Iterable<int>.generate(a.length).every((i) => _same(a[i], b[i]));
  }
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _same(a[k], b[k]));
  }
  return a == b;
}

class _PlatformControl extends StatefulWidget {
  const _PlatformControl({
    super.key,
    required this.config,
    required this.onEvent,
    required this.eager,
  });
  final Map<String, Object?> config;
  final NativeEvent? onEvent;
  final bool eager;
  @override
  State<_PlatformControl> createState() => _PlatformControlState();
}

class _PlatformControlState extends State<_PlatformControl> {
  static const _type = 'liquid_glass_controls/control';
  MethodChannel? _channel;
  int _serial = 0;
  Future<void> _sync() async {
    try {
      await _channel?.invokeMethod<void>('update', widget.config);
    } on MissingPluginException {
      if (mounted) rethrow;
    }
  }

  void _attach(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel('$_type/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      if (!mounted || channel != _channel) return;
      final serial = ++_serial;
      widget.onEvent?.call(call.method, call.arguments);
      // Reconcile a rejected controlled value, ignoring superseded events.
      if (call.method == 'select' || call.method == 'change') {
        await WidgetsBinding.instance.endOfFrame;
        if (mounted &&
            serial == _serial &&
            widget.config['value'] != call.arguments) {
          await _sync();
        }
      }
    });
    _sync();
  }

  @override
  void didUpdateWidget(_PlatformControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_same(oldWidget.config, widget.config)) _sync();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: _type,
    creationParams: widget.config,
    creationParamsCodec: const StandardMessageCodec(),
    onPlatformViewCreated: _attach,
    gestureRecognizers: {
      if (widget.eager)
        Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
    },
  );
}
