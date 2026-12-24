import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';
import 'package:liquid_glass_controls/src/liquid.dart' show LiquidRim;

Widget host(Widget child, {bool reduced = false, bool rtl = false}) =>
    CupertinoApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Center(child: SizedBox(width: 300, child: child)),
        ),
      ),
    );

void main() {
  LiquidRim rim(WidgetTester t) => t.widget<LiquidRim>(find.byType(LiquidRim));
  testWidgets(
    'hold follows the finger without changing hit size and cancel settles',
    (t) async {
      int taps = 0;
      await t.pumpWidget(
        host(GlassButton(label: 'Press', onPressed: () => taps++)),
      );
      final button = find.byType(GlassButton);
      final rect = t.getRect(button);
      final g = await t.startGesture(rect.centerLeft + const Offset(40, 0));
      await t.pump();
      await t.pump(const Duration(milliseconds: 185));
      expect(rim(t).pressure, closeTo(1, .01));
      expect(rim(t).light.x, lessThan(0));
      await g.moveTo(rect.centerRight - const Offset(40, 0));
      await t.pump();
      expect(rim(t).light.x, greaterThan(0));
      expect(t.getRect(button), rect);
      await g.cancel();
      await t.pumpAndSettle();
      expect(taps, 0);
      expect(rim(t).pressure, 0);
      await t.tap(button);
      await t.pump();
      expect(rim(t).pressure, greaterThan(0));
      await t.pumpAndSettle();
      expect(taps, 1);
      expect(rim(t).pressure, 0);
    },
  );
  testWidgets('slider expands, keeps the lens while dragging and contracts', (
    t,
  ) async {
    await t.pumpWidget(host(GlassSlider(value: .5, onChanged: (_) {})));
    final thumb = find.byType(LiquidRim);
    final original = t.getSize(thumb);
    final g = await t.startGesture(t.getCenter(thumb));
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(t.getSize(thumb).height, greaterThan(original.height + 10));
    await g.moveBy(const Offset(90, 0));
    await t.pumpAndSettle();
    expect(
      t.getCenter(thumb).dx,
      greaterThan(t.getCenter(find.byType(GlassSlider)).dx + 75),
    );
    expect(rim(t).pressure, 1);
    await g.up();
    await t.pumpAndSettle();
    expect(t.getSize(thumb), original);
  });
  testWidgets('disabled controls stay still and reduce motion has no travel', (
    t,
  ) async {
    await t.pumpWidget(host(const GlassButton(label: 'Hold', onPressed: null)));
    final press = await t.startGesture(t.getCenter(find.text('Hold')));
    await t.pumpAndSettle();
    expect(rim(t).pressure, 0);
    await press.up();
    await t.pumpWidget(
      host(GlassSlider(value: .5, onChanged: (_) {}), reduced: true),
    );
    final lens = find.byType(LiquidRim);
    final size = t.getSize(lens);
    final g = await t.startGesture(t.getCenter(lens));
    await t.pumpAndSettle();
    expect(t.getSize(lens), size);
    await g.up();
    await t.pumpAndSettle();
    expect(rim(t).pressure, 0);
  });
  for (final rtl in [false, true]) {
    testWidgets(
      'segment drag commits once, skips disabled destinations and cancels, rtl=$rtl',
      (t) async {
        final changes = <int>[];
        await t.pumpWidget(
          host(
            GlassSegmentedControl(
              options: const [
                GlassOption(0, 'One'),
                GlassOption(1, 'Two'),
                GlassOption(2, 'Three', enabled: false),
              ],
              value: 0,
              onChanged: changes.add,
            ),
            rtl: rtl,
          ),
        );
        final origin = t.getCenter(find.text('One'));
        final mid = t.getCenter(find.text('Two'));
        final end = t.getCenter(find.text('Three'));
        for (final target in [mid, end]) {
          final g = await t.startGesture(origin);
          await g.moveTo(target);
          await t.pumpAndSettle();
          expect(changes, isEmpty);
          expect(t.getCenter(find.byType(LiquidRim)).dx, closeTo(target.dx, 1));
          if (target == mid) {
            await g.cancel();
          } else {
            await g.up();
          }
          await t.pumpAndSettle();
          expect(t.getCenter(find.byType(LiquidRim)).dx, closeTo(origin.dx, 1));
        }
        await t.dragFrom(origin, mid - origin);
        await t.pumpAndSettle();
        expect(changes, [1]);
      },
    );
  }
  testWidgets(
    'dragging tabs previews the lens and defers routing until release',
    (t) async {
      final events = <int>[];
      await t.pumpWidget(
        host(
          GlassTabBar(
            tabs: const [
              GlassTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
              GlassTab(label: 'Saved', icon: Icon(CupertinoIcons.heart)),
            ],
            index: 0,
            onChanged: events.add,
          ),
        ),
      );
      final g = await t.startGesture(t.getCenter(find.text('Home')));
      await g.moveTo(t.getCenter(find.text('Saved')));
      await t.pumpAndSettle();
      expect(events, isEmpty);
      expect(
        t.getCenter(find.byType(LiquidRim)).dx,
        closeTo(t.getCenter(find.text('Saved')).dx, 1),
      );
      await g.up();
      await t.pumpAndSettle();
      expect(events, [1]);
    },
  );
}
