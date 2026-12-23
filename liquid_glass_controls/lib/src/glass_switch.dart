import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'flutter_switch.dart';
import 'theme.dart';
import 'platform.dart';

/// Selects how [GlassSwitch] draws and handles input.
enum GlassSwitchRenderer {
  /// Use the system SwiftUI switch on iOS 26+, otherwise draw it in Flutter.
  automatic,

  /// Draw in Flutter, including on iOS 26+. Useful for comparisons.
  flutter,
}

/// An iOS-style switch with a 63 × 28 track and extra room for the pressed glass.
///
/// The parent owns [value]. Update it from [onChanged] to accept a change.
/// Give the control a [semanticLabel] when the surrounding row has a visual label.
class GlassSwitch extends StatefulWidget {
  const GlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.activeColor,
    this.renderer = GlassSwitchRenderer.automatic,
  });

  /// Whether the switch is on.
  final bool value;

  /// Called once per completed change. Null disables the control.
  final ValueChanged<bool>? onChanged;

  /// Accessible name for this switch, for example "Notifications".
  final String? semanticLabel;

  /// Overrides the default system green when on.
  final Color? activeColor;

  /// The renderer to use. Defaults to platform detection.
  final GlassSwitchRenderer renderer;

  @override
  State<GlassSwitch> createState() => _GlassSwitchState();
}

class _GlassSwitchState extends State<GlassSwitch> {
  bool _subscribed = false;
  @override
  Widget build(BuildContext context) {
    final native =
        widget.renderer == GlassSwitchRenderer.automatic &&
        GlassCapabilities.candidate(context);
    if (native && !_subscribed && !GlassCapabilities.available) {
      _subscribed = true;
      GlassCapabilities.probe().then((ready) {
        if (mounted && ready) setState(() {});
      });
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final color = CupertinoDynamicColor.maybeResolve(
      widget.activeColor,
      context,
    );
    // The pressed thumb extends past the 63-point track at both ends.
    return SizedBox(
      width: 87,
      height: 52,
      child: native && GlassCapabilities.available
          ? _NativeSwitch(
              config: {
                'value': widget.value,
                'enabled': widget.onChanged != null,
                'label': widget.semanticLabel ?? '',
                'color': color?.toARGB32(),
                'dark': dark,
                'rtl': rtl,
              },
              onChanged: widget.onChanged,
            )
          : FlutterSwitch(
              value: widget.value,
              onChanged: widget.onChanged,
              semanticLabel: widget.semanticLabel,
              dark: dark,
              simplified:
                  GlassTheme.rendererOf(context) == GlassRenderer.blur ||
                  GlassTheme.opaqueOf(context),
              rtl: rtl,
              activeColor:
                  color ??
                  (dark ? const Color(0xff30d158) : const Color(0xff34c759)),
            ),
    );
  }
}

class _NativeSwitch extends StatefulWidget {
  const _NativeSwitch({required this.config, required this.onChanged});
  final Map<String, Object?> config;
  final ValueChanged<bool>? onChanged;

  @override
  State<_NativeSwitch> createState() => _NativeSwitchState();
}

class _NativeSwitchState extends State<_NativeSwitch> {
  static const _type = 'liquid_glass_controls/switch';
  MethodChannel? _channel;

  Future<void> _sync() async {
    await _channel?.invokeMethod<void>('update', widget.config);
  }

  void _created(int id) {
    if (!mounted) return;
    final channel = MethodChannel('$_type/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      if (!mounted || call.method != 'changed') return;
      widget.onChanged?.call(call.arguments as bool);
      // If the parent rejected a change it may not have rebuilt at all.
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && widget.config['value'] != call.arguments) await _sync();
    });
    _sync();
  }

  @override
  void didUpdateWidget(_NativeSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!mapEquals(oldWidget.config, widget.config)) _sync();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: _type,
    onPlatformViewCreated: _created,
    creationParams: widget.config,
    creationParamsCodec: const StandardMessageCodec(),
    gestureRecognizers: {
      // Let UIKit see touch-down immediately, including a stationary hold.
      if (widget.onChanged != null)
        Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
    },
  );
}
