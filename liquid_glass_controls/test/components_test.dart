import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';

Widget host(
  Widget child, {
  GlassRenderer mode = GlassRenderer.flutter,
  bool opaque = false,
}) => GlassTheme(
  renderer: mode,
  reduceTransparency: opaque,
  child: CupertinoApp(
    home: CupertinoPageScaffold(
      child: Center(child: SizedBox(width: 304, child: child)),
    ),
  ),
);

void main() {
  testWidgets('button actions survive rebuilds and cancellation', (t) async {
    int calls = 0;
    await t.pumpWidget(
      host(GlassButton(label: 'Test', onPressed: () => calls++)),
    );
    final button = find.byType(GlassButton);
    final g = await t.startGesture(t.getCenter(button));
    await t.pump(const Duration(milliseconds: 160));
    await g.cancel();
    await t.pumpAndSettle();
    expect(calls, 0);
    await t.tap(button);
    await t.pumpAndSettle();
    expect(calls, 1);
    await t.pumpWidget(host(const GlassButton(label: 'Test', onPressed: null)));
    await t.tap(button);
    expect(calls, 1);
  });
  testWidgets(
    'custom button exposes one action and disabled icons stay inert',
    (t) async {
      int calls = 0;
      await t.pumpWidget(
        host(
          Row(
            children: [
              GlassButton.custom(
                semanticLabel: 'Avatar',
                onPressed: () => calls++,
                child: const Text('A'),
              ),
              const GlassIconButton(
                semanticLabel: 'Add',
                icon: Icon(CupertinoIcons.add),
                onPressed: null,
              ),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('Avatar'), findsOneWidget);
      await t.tap(find.text('A'));
      await t.tap(find.byType(GlassIconButton));
      await t.pumpAndSettle();
      expect(calls, 1);
    },
  );
  testWidgets(
    'group collapses and hidden actions leave the accessibility tree',
    (t) async {
      final events = <int>[];
      Widget group(bool expanded) => host(
        GlassButtonGroup(
          expanded: expanded,
          actions: [
            GlassAction(
              label: 'Add',
              onPressed: () => events.add(0),
              icon: const Icon(CupertinoIcons.add),
            ),
            GlassAction(
              label: 'More',
              onPressed: () => events.add(1),
              icon: const Icon(CupertinoIcons.ellipsis),
            ),
          ],
        ),
      );
      await t.pumpWidget(group(true));
      await t.tap(find.byIcon(CupertinoIcons.ellipsis));
      await t.pumpAndSettle();
      await t.pumpWidget(group(false));
      await t.pumpAndSettle();
      expect(find.semantics.byLabel('More'), findsNothing);
      await t.tap(find.byIcon(CupertinoIcons.add));
      await t.pumpAndSettle();
      expect(events, [1, 0]);
    },
  );
  testWidgets('blur and opaque surfaces preserve the same bounds', (t) async {
    const panel = GlassContainer(height: 62, child: Text('Label'));
    await t.pumpWidget(host(panel, mode: GlassRenderer.blur));
    final size = t.getSize(find.byType(GlassContainer));
    expect(find.byType(BackdropFilter), findsOneWidget);
    await t.pumpWidget(host(panel, opaque: true));
    expect(t.getSize(find.byType(GlassContainer)), size);
    expect(find.byType(BackdropFilter), findsNothing);
  });
  testWidgets(
    'slider reports discrete values, drag boundaries and cancellation',
    (t) async {
      var value = .5;
      final changes = <double>[], starts = <double>[], ends = <double>[];
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, update) => GlassSlider(
              value: value,
              divisions: 4,
              onChanged: (v) => update(() {
                value = v;
                changes.add(v);
              }),
              onChangeStart: starts.add,
              onChangeEnd: ends.add,
            ),
          ),
        ),
      );
      final slider = find.byType(GlassSlider);
      await t.drag(slider, const Offset(240, 0));
      await t.pumpAndSettle();
      expect(value, 1);
      expect(starts, [.5]);
      expect(ends, [1]);
      final drag = await t.startGesture(t.getCenter(slider));
      await drag.moveBy(const Offset(-250, 0));
      await t.pump();
      await drag.cancel();
      await t.pumpAndSettle();
      expect(changes.last, 0);
      expect(ends, [1]);
    },
  );
  testWidgets('segments and picker respect disabled choices', (t) async {
    const options = [
      GlassOption(0, 'A'),
      GlassOption(1, 'B'),
      GlassOption(2, 'C', enabled: false),
    ];
    final events = <int>[];
    await t.pumpWidget(
      host(
        GlassSegmentedControl(
          options: options,
          value: 0,
          onChanged: events.add,
        ),
      ),
    );
    await t.tap(find.text('B'));
    await t.pumpAndSettle();
    await t.tap(find.text('C'));
    await t.pumpAndSettle();
    expect(events, [1]);
    await t.pumpWidget(
      host(
        GlassPicker(
          label: 'Type',
          options: options,
          value: 0,
          onChanged: events.add,
        ),
      ),
    );
    await t.tap(find.text('A'));
    await t.pumpAndSettle();
    await t.tap(find.text('C'));
    await t.pumpAndSettle();
    await t.tap(find.text('B'));
    await t.pumpAndSettle();
    expect(events, [1, 1]);
  });
  testWidgets(
    'controller selection survives rebuilds and search cancellation',
    (t) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      int cancels = 0;
      Widget search() => host(
        GlassSearchBar(controller: controller, onCancel: () => cancels++),
      );
      await t.pumpWidget(search());
      await t.enterText(find.byType(CupertinoTextField), 'Hello');
      controller.selection = const TextSelection.collapsed(offset: 2);
      await t.pumpWidget(search());
      await t.pumpAndSettle();
      expect(controller.selection.baseOffset, 2);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(cancels, 1);
      expect(controller.text, isEmpty);
    },
  );
  testWidgets(
    'tab reselection and changing destinations have distinct callbacks',
    (t) async {
      final selections = <int>[], repeats = <int>[];
      await t.pumpWidget(
        host(
          GlassTabBar(
            index: 0,
            onChanged: selections.add,
            onReselect: repeats.add,
            tabs: const [
              GlassTab(label: 'Photos', icon: Icon(CupertinoIcons.photo)),
              GlassTab(label: 'Add', icon: Icon(CupertinoIcons.add)),
            ],
          ),
        ),
      );
      await t.tap(find.text('Photos'));
      await t.pumpAndSettle();
      await t.tap(find.text('Add'));
      await t.pumpAndSettle();
      expect(selections, [1]);
      expect(repeats, [0]);
    },
  );
  testWidgets('back and toolbar each invoke one callback', (t) async {
    final taps = <String>[];
    await t.pumpWidget(
      host(
        GlassNavigationBar(
          title: 'Photos',
          onBack: () => taps.add('Back'),
          actions: [
            GlassAction(
              label: 'Add',
              onPressed: () => taps.add('Add'),
              icon: const Icon(CupertinoIcons.add),
            ),
          ],
        ),
      ),
    );
    await t.tap(find.byIcon(CupertinoIcons.back));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(CupertinoIcons.add));
    await t.pumpAndSettle();
    expect(taps, ['Back', 'Add']);
  });
  testWidgets(
    'context menu honors disabled entries, outside dismissal and selection',
    (t) async {
      int calls = 0;
      await t.pumpWidget(
        host(
          GlassContextMenu(
            label: 'Details',
            actions: [
              const GlassAction(label: 'Share', onPressed: null),
              GlassAction(label: 'Save', onPressed: () => calls++),
            ],
          ),
        ),
      );
      await t.longPress(find.text('Details'));
      await t.pumpAndSettle();
      await t.tap(find.text('Share'));
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(calls, 0);
      await t.longPress(find.text('Details'));
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(calls, 1);
    },
  );
  for (final sheet in [false, true]) {
    testWidgets('structured presentation sheet=$sheet dismisses once', (
      t,
    ) async {
      int calls = 0, dismissals = 0;
      final actions = [GlassAction(label: 'Save', onPressed: () => calls++)];
      await t.pumpWidget(
        host(
          sheet
              ? GlassPresentation.sheet(
                  label: 'Go',
                  title: 'Title',
                  message: 'Message',
                  actions: actions,
                  onDismiss: () => dismissals++,
                )
              : GlassPresentation.popover(
                  label: 'Go',
                  title: 'Title',
                  message: 'Message',
                  actions: actions,
                  onDismiss: () => dismissals++,
                ),
        ),
      );
      await t.tap(find.text('Go'));
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(calls, 1);
      expect(dismissals, 1);
    });
  }
}
