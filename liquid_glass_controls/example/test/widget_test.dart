import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';
import 'package:liquid_glass_controls_example/main.dart';
import 'package:liquid_glass_controls_example/gallery_artwork.dart';
import 'package:liquid_glass_controls_example/switch_demo.dart' show Comparison;

void main() {
  testWidgets('gallery can render a landscape without local photographs', (
    t,
  ) async {
    await t.pumpWidget(
      const CupertinoApp(home: GalleryArtwork('no-such-photo')),
    );
    expect(find.byType(Image), findsNothing);
    expect(
      find.descendant(
        of: find.byType(GalleryArtwork),
        matching: find.byType(CustomPaint),
      ),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });

  for (final name in ['switch', 'slider', 'glass']) {
    testWidgets('consuming app bundles the $name shader', (tester) async {
      final shader = await tester.runAsync(() async {
        final p = await ui.FragmentProgram.fromAsset(
          'packages/liquid_glass_controls/shaders/$name.frag',
        );
        return p.fragmentShader();
      });
      expect(shader, isNotNull);
      shader?.dispose();
    });
  }
  testWidgets('the switches in the comparison are independent', (tester) async {
    await tester.pumpWidget(const CupertinoApp(home: Comparison()));
    final controls = find.byType(GlassSwitch);
    expect(controls, findsNWidgets(2));
    await tester.tap(controls.last);
    await tester.pumpAndSettle();
    expect(tester.widget<GlassSwitch>(controls.first).value, isTrue);
    expect(tester.widget<GlassSwitch>(controls.last).value, isFalse);
  });

  testWidgets('the gallery allows switching renderer and browsing each page', (
    t,
  ) async {
    await t.pumpWidget(const Gallery());
    await t.pumpAndSettle();
    for (final label in [
      'Shader',
      'Blur',
      'Auto',
      'Controls',
      'Standard',
      'Overlays',
      'Open menu',
      'Save',
    ]) {
      await t.tap(find.text(label).last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: label);
    }
    expect(find.text('Saved'), findsOneWidget);
    await t.tap(find.text('Alert'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.text('Canceled'), findsOneWidget);
  });

  testWidgets('small phone, landscape and large type layouts', (t) async {
    addTearDown(() => t.binding.setSurfaceSize(null));
    for (final size in [const Size(320, 640), const Size(740, 360)]) {
      await t.binding.setSurfaceSize(size);
      await t.pumpWidget(
        CupertinoApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(1.5),
            ),
            child: Home(
              key: ValueKey(size),
              onMode: (_) {},
              onTheme: (_) {},
              onOpaque: (_) {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final label in ['Controls', 'Overlays']) {
        await t.tap(find.text(label).last);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    }
  });

  for (final placeholder in ['Name', 'Search']) {
    testWidgets('keyboard clears the floating tabs for $placeholder', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 800);
      addTearDown(t.view.reset);

      await t.pumpWidget(const Gallery());
      await t.pumpAndSettle();
      await t.tap(find.text('Controls').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Shader'));
      await t.pumpAndSettle();
      final field = find.byWidgetPredicate(
        (widget) =>
            widget is CupertinoTextField && widget.placeholder == placeholder,
      );
      expect(find.byType(GlassTabBar), findsOneWidget);

      await t.tap(field);
      await t.pump();
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();

      expect(find.byType(GlassTabBar), findsNothing);
      expect(t.getRect(field).bottom, lessThanOrEqualTo(500));
      final editor = find.descendant(
        of: field,
        matching: find.byType(EditableText),
      );
      expect(t.widget<EditableText>(editor).focusNode.hasFocus, isTrue);

      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(find.byType(GlassTabBar), findsOneWidget);
    });
  }
}
