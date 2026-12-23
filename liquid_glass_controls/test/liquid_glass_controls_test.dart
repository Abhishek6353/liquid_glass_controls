import 'dart:ui' show Tristate;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';

void main() {
  final control = find.byType(GlassSwitch);
  Widget host({
    bool value = false,
    ValueChanged<bool>? changed,
    TextDirection direction = TextDirection.ltr,
    bool reduceMotion = false,
  }) => CupertinoApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Directionality(
        textDirection: direction,
        child: Center(
          child: GlassSwitch(
            semanticLabel: 'Notifications',
            renderer: GlassSwitchRenderer.flutter,
            value: value,
            onChanged: changed,
          ),
        ),
      ),
    ),
  );

  testWidgets('one callback per tap and parent owns the value', (tester) async {
    final changes = <bool>[];
    await tester.pumpWidget(host(changed: changes.add));
    expect(tester.getSize(control), const Size(87, 52));
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(changes, [true, true]);
    await tester.pumpWidget(host(changed: changes.add, value: true));
    await tester.pumpAndSettle();
    expect(changes, [true, true]);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(changes, [true, true, false]);
  });

  for (final direction in TextDirection.values) {
    testWidgets(
      'drag in $direction commits on release, cancellation does not',
      (tester) async {
        final changes = <bool>[];
        await tester.pumpWidget(
          host(changed: changes.add, direction: direction),
        );
        final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
        final start = tester.getCenter(control) - Offset(sign * 11, 0);
        for (final cancel in [true, false]) {
          final gesture = await tester.startGesture(start);
          await tester.pump(const Duration(milliseconds: 260));
          await gesture.moveBy(Offset(22 * sign, 0));
          await tester.pump();
          expect(changes, isEmpty);
          if (cancel) {
            await gesture.cancel();
          } else {
            await gesture.up();
          }
          await tester.pumpAndSettle();
          expect(changes, cancel ? <bool>[] : [true]);
        }
      },
    );
  }

  testWidgets('a vertical scroll restores the resting appearance', (
    tester,
  ) async {
    final key = GlobalKey();
    final changes = <bool>[];
    await tester.pumpWidget(
      CupertinoApp(
        home: ListView(
          children: [
            Center(
              child: RepaintBoundary(
                key: key,
                child: GlassSwitch(
                  value: true,
                  onChanged: changes.add,
                  renderer: GlassSwitchRenderer.flutter,
                ),
              ),
            ),
            const SizedBox(height: 1300),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final initial = boundary.toImageSync();
    addTearDown(initial.dispose);
    final gesture = await tester.startGesture(tester.getCenter(control));
    await tester.pump(const Duration(milliseconds: 20));
    await gesture.moveBy(const Offset(0, 32));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
    await expectLater(find.byKey(key), matchesReferenceImage(initial));
  });

  testWidgets('disabled and canceled gestures have no side effects', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(host(changed: changes.add));
    await tester.drag(control, const Offset(0, 45));
    await tester.pumpAndSettle();
    await tester.drag(control, const Offset(-27, 0));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(control));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pumpWidget(host());
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tap(control);
    expect(changes, isEmpty);
  });

  testWidgets(
    'one accessible switch and keyboard activation with reduced motion',
    (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        host(value: true, changed: changes.add, reduceMotion: true),
      );
      final target = find.bySemanticsLabel('Notifications');
      expect(target, findsOneWidget);
      expect(
        tester.getSemantics(target).flagsCollection.isToggled,
        Tristate.isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(changes, [false]);
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(target).flagsCollection.isEnabled,
        Tristate.isFalse,
      );
    },
  );
}
