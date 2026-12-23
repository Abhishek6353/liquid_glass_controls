import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';
import 'package:liquid_glass_controls/src/backdrop_group.dart'
    show GlassFrameBudget;

Widget _host(Widget child, {bool reduced = false, bool highContrast = false}) =>
    CupertinoApp(
      home: MediaQuery(
        data: MediaQueryData(
          disableAnimations: reduced,
          highContrast: highContrast,
        ),
        child: CupertinoPageScaffold(
          child: Center(child: SizedBox(width: 300, child: child)),
        ),
      ),
    );

void main() {
  testWidgets('a negative iOS glass probe falls back and remains interactive', (
    t,
  ) async {
    const channel = MethodChannel('liquid_glass_controls');
    int probes = 0, actions = 0;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final messenger = t.binding.defaultBinaryMessenger;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
    });
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'supportsGlass');
      probes++;
      return false;
    });
    try {
      await t.pumpWidget(
        _host(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassButton(label: 'Send', onPressed: () => actions++),
              GlassSwitch(
                value: false,
                onChanged: (_) => actions++,
                semanticLabel: 'Post',
              ),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(probes, 1);
      expect(find.byType(UiKitView), findsNothing);
      await t.tap(find.byType(GlassButton));
      await t.tap(find.byType(GlassSwitch));
      await t.pumpAndSettle();
      expect(actions, 2);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets(
    'adjacent tap and long press menus have independent accessibility targets',
    (t) async {
      var archived = 0;
      final actions = [
        GlassAction(label: 'Archive', onPressed: () => archived++),
        const GlassAction(label: 'Share', onPressed: null),
      ];
      await t.pumpWidget(
        _host(
          Row(
            children: [
              Expanded(
                child: GlassMenu(label: 'Open menu', actions: actions),
              ),
              Expanded(
                child: GlassContextMenu(
                  label: 'Touch and hold',
                  actions: actions,
                ),
              ),
            ],
          ),
        ),
      );
      final tap = t.getSemantics(find.bySemanticsLabel('Open menu'));
      final hold = t.getSemantics(find.bySemanticsLabel('Touch and hold'));
      expect(tap.id, isNot(hold.id));
      expect(tap.getSemanticsData().hasAction(ui.SemanticsAction.tap), isTrue);
      expect(
        hold.getSemanticsData().hasAction(ui.SemanticsAction.longPress),
        isTrue,
      );
      t.semantics.performAction(
        find.semantics.byLabel('Touch and hold'),
        ui.SemanticsAction.longPress,
      );
      await t.pumpAndSettle();
      expect(find.text('Archive'), findsOneWidget);
      final share = t.getSemantics(find.bySemanticsLabel('Share'));
      expect(share.flagsCollection.isEnabled, ui.Tristate.isFalse);
      expect(
        share.getSemanticsData().hasAction(ui.SemanticsAction.tap),
        isFalse,
      );
      await t.tap(find.text('Share'));
      await t.pumpAndSettle();
      expect(find.text('Archive'), findsOneWidget);
      t.semantics.performAction(
        find.semantics.byLabel('Archive'),
        ui.SemanticsAction.tap,
      );
      await t.pumpAndSettle();
      expect(archived, 1);
      expect(find.text('Archive'), findsNothing);
    },
  );

  test(
    'adaptive blur ignores isolated spikes and detects sustained raster cost',
    () {
      for (final hz in [60.0, 120.0]) {
        final budget = GlassFrameBudget();
        final step = (1000000 / hz).round();
        var timestamp = 0;
        bool add(bool slow) =>
            budget.record(timestamp += step, slow ? step * 2 : step, hz);
        for (int i = 0; i < 24; i++) {
          expect(add(i < 17), isFalse);
        }
        for (int i = 0; i < 23; i++) {
          expect(add(true), isFalse);
        }
        timestamp += 500000;
        for (int i = 0; i < 23; i++) {
          expect(add(i < 18), isFalse);
        }
        expect(add(false), isTrue);
        expect(add(true), isFalse);
      }
    },
  );
  testWidgets('group shares non-overlapping blurs and supports opt-out', (
    t,
  ) async {
    Widget group(bool enabled) => _host(
      GlassTheme(
        renderer: GlassRenderer.blur,
        child: GlassBackdropGroup(
          enabled: enabled,
          child: const Row(
            children: [
              GlassContainer(width: 96, height: 48, child: Text('One')),
              GlassContainer(width: 96, height: 48, child: Text('Two')),
            ],
          ),
        ),
      ),
    );
    await t.pumpWidget(group(true));
    final keys = t
        .widgetList<BackdropFilter>(find.byType(BackdropFilter))
        .map((f) => f.backdropGroupKey)
        .toList();
    expect(keys, hasLength(2));
    expect(keys.first, isNotNull);
    expect(keys.first, same(keys.last));
    await t.pumpWidget(group(false));
    for (final f in t.widgetList<BackdropFilter>(find.byType(BackdropFilter))) {
      expect(f.backdropGroupKey, isNull);
    }
  });
  testWidgets(
    'opaque tint and high contrast skip expensive background filters',
    (t) async {
      const testSurface = GlassContainer(height: 60, child: Text('Glass'));
      await t.pumpWidget(_host(testSurface, highContrast: true));
      expect(find.byType(BackdropFilter), findsNothing);
      await t.pumpWidget(
        _host(
          const GlassContainer(
            height: 60,
            style: GlassStyle(tint: Color(0xfff12200)),
            child: Text('Glass'),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      await t.pumpWidget(_host(testSurface));
      expect(find.byType(BackdropFilter), findsOneWidget);
    },
  );
  testWidgets(
    'screen reader adjusts a slider within its range and disabled state',
    (t) async {
      var value = 50.0;
      Widget slider(bool enabled) => _host(
        StatefulBuilder(
          builder: (context, update) => GlassSlider(
            min: 25,
            max: 75,
            value: value,
            divisions: 2,
            semanticLabel: 'Exposure',
            onChanged: enabled ? (v) => update(() => value = v) : null,
          ),
        ),
      );
      await t.pumpWidget(slider(true));
      final f = find.bySemanticsLabel('Exposure');
      expect(f, findsOneWidget);
      Future<void> perform(ui.SemanticsAction action) async {
        t.semantics.performAction(find.semantics.byLabel('Exposure'), action);
        await t.pump();
      }

      expect(t.getSemantics(f).value, '50%');
      await perform(ui.SemanticsAction.increase);
      expect(value, 75);
      await perform(ui.SemanticsAction.increase);
      expect(value, 75);
      await perform(ui.SemanticsAction.decrease);
      expect(value, 50);
      await t.pumpWidget(slider(false));
      expect(
        t
            .getSemantics(f)
            .getSemanticsData()
            .hasAction(ui.SemanticsAction.increase),
        isFalse,
      );
    },
  );
  testWidgets('right-to-left slider reverses taps and drag direction', (
    t,
  ) async {
    final values = <double>[];
    await t.pumpWidget(
      _host(
        Directionality(
          textDirection: TextDirection.rtl,
          child: GlassSlider(value: .5, onChanged: values.add),
        ),
      ),
    );
    final slider = find.byType(GlassSlider);
    await t.tapAt(t.getTopLeft(slider) + const Offset(6, 24));
    await t.pumpAndSettle();
    expect(values.last, 1);
    await t.drag(slider, const Offset(149, 0));
    await t.pumpAndSettle();
    expect(values.last, 0);
  });
  testWidgets(
    'disabled buttons and menu actions are not announced as actionable',
    (t) async {
      await t.pumpWidget(
        _host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassButton(label: 'Update', onPressed: null),
              GlassMenu(label: 'Options', actions: []),
            ],
          ),
        ),
      );
      for (final name in ['Update', 'Options']) {
        final node = t.getSemantics(find.bySemanticsLabel(name));
        expect(node.flagsCollection.isEnabled, ui.Tristate.isFalse);
        expect(
          node.getSemanticsData().hasAction(ui.SemanticsAction.tap),
          isFalse,
        );
      }
    },
  );
  testWidgets('reduced motion suppresses group and tab animations', (t) async {
    Widget scene(int i) => _host(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassGroup(expanded: i == 0, children: const [Text('A'), Text('B')]),
          GlassTabBar(
            index: i,
            onChanged: (_) {},
            tabs: const [
              GlassTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
              GlassTab(label: 'Saved', icon: Icon(CupertinoIcons.heart)),
            ],
          ),
        ],
      ),
      reduced: true,
    );
    await t.pumpWidget(scene(0));
    await t.pumpAndSettle();
    await t.pumpWidget(scene(1));
    await t.pump();
    expect(find.semantics.byLabel('B'), findsNothing);
    expect(
      t
          .widget<AnimatedPositionedDirectional>(
            find.byType(AnimatedPositionedDirectional),
          )
          .duration,
      Duration.zero,
    );
    expect(
      t.getSemantics(find.bySemanticsLabel('Saved')).flagsCollection.isSelected,
      ui.Tristate.isTrue,
    );
  });
  testWidgets('confirm, cancel and system back return safe alert results', (
    t,
  ) async {
    final results = <bool>[];
    await t.pumpWidget(
      _host(
        Builder(
          builder: (ctx) => GlassButton(
            label: 'Ask',
            onPressed: () async {
              results.add(
                await showGlassAlert(
                  context: ctx,
                  title: 'Proceed?',
                  message: 'Confirm',
                  confirmLabel: 'Yes',
                ),
              );
            },
          ),
        ),
      ),
    );
    for (final response in ['Yes', 'Cancel', 'Back']) {
      await t.tap(find.text('Ask'));
      await t.pumpAndSettle();
      if (response == 'Back') {
        await t.binding.handlePopRoute();
      } else {
        await t.tap(find.text(response));
      }
      await t.pumpAndSettle();
    }
    expect(results, [true, false, false]);
  });
  testWidgets(
    'editing and submitting a field retain selection through a theme change',
    (t) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final events = <String>[];
      Widget field(GlassRenderer mode) => _host(
        GlassTheme(
          renderer: mode,
          child: GlassTextField(
            controller: controller,
            onSubmitted: events.add,
          ),
        ),
      );
      await t.pumpWidget(field(GlassRenderer.flutter));
      await t.enterText(find.byType(CupertinoTextField), 'Glass');
      controller.selection = const TextSelection(
        baseOffset: 1,
        extentOffset: 4,
      );
      await t.pumpWidget(field(GlassRenderer.blur));
      await t.pump();
      expect(controller.selection.textInside(controller.text), 'las');
      await t.testTextInput.receiveAction(TextInputAction.done);
      expect(events, ['Glass']);
    },
  );
}
