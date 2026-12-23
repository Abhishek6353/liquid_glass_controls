import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';

void main() => runApp(const Gallery());

class Gallery extends StatelessWidget {
  const Gallery({super.key});
  @override
  Widget build(BuildContext context) =>
      const CupertinoApp(debugShowCheckedModeBanner: false, home: Comparison());
}

class Comparison extends StatefulWidget {
  const Comparison({super.key});

  @override
  State<Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<Comparison> {
  bool automatic = true;
  bool flutter = true;

  @override
  Widget build(BuildContext context) {
    final android = defaultTargetPlatform == TargetPlatform.android;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 35, 16, 24),
          children: [
            _SwitchRow(
              description: android
                  ? 'Automatic · Flutter on Android'
                  : 'Automatic · SwiftUI on iOS 26 and later',
              value: automatic,
              onChanged: (value) => setState(() => automatic = value),
              renderer: GlassSwitchRenderer.automatic,
            ),
            const SizedBox(height: 32),
            _SwitchRow(
              description: android
                  ? 'Flutter · Forced renderer'
                  : 'Flutter · Same renderer as Android',
              value: flutter,
              onChanged: (value) => setState(() => flutter = value),
              renderer: GlassSwitchRenderer.flutter,
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.description,
    required this.value,
    required this.onChanged,
    required this.renderer,
  });
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;
  final GlassSwitchRenderer renderer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
            context,
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 16, end: 2),
          child: Row(
            children: [
              const Expanded(
                child: ExcludeSemantics(child: Text('Notifications')),
              ),
              GlassSwitch(
                value: value,
                semanticLabel: 'Notifications',
                onChanged: onChanged,
                renderer: renderer,
              ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 16, end: 16, top: 8),
        child: Text(
          description,
          style: TextStyle(
            fontSize: 13,
            height: 16 / 13,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
      ),
    ],
  );
}
