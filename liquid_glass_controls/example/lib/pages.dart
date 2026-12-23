import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';
import 'switch_demo.dart' show Comparison;

const _gap = SizedBox(height: 12);
const _space = SizedBox(width: 10);

class _Page extends StatelessWidget {
  const _Page(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xff152640), Color(0xff10141b), Color(0xff191628)]
              : const [Color(0xffd5e7ff), Color(0xfff1f4fb), Color(0xffeeeafd)],
        ),
      ),
      child: ListView(
        key: PageStorageKey(title),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          20,
          inset.top + 76,
          20,
          inset.bottom + 120,
        ),
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 34,
                letterSpacing: -1.1,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label, {this.detail});
  final String label;
  final String? detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 2, 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
        if (detail != null)
          Text(
            detail!,
            style: TextStyle(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
              fontSize: 14,
            ),
          ),
      ],
    ),
  );
}

class ControlsPage extends StatefulWidget {
  const ControlsPage({super.key, required this.onOpaque});
  final ValueChanged<bool> onOpaque;
  @override
  State<ControlsPage> createState() => _ControlsPageState();
}

class _ControlsPageState extends State<ControlsPage> {
  int taps = 0;
  bool liked = false, enabled = true;
  double progress = .48;
  int segment = 1, quality = 0;
  String query = '';
  void increment() => setState(() => taps++);
  @override
  Widget build(BuildContext context) => _Page('Controls', [
    _Heading('Buttons', detail: taps == 1 ? '1 action' : '$taps actions'),
    Row(
      children: [
        Expanded(
          child: GlassButton(label: 'Standard', onPressed: increment),
        ),
        _space,
        Expanded(
          child: GlassButton(
            label: 'Prominent',
            prominent: true,
            onPressed: increment,
          ),
        ),
        _space,
        GlassIconButton(
          icon: Icon(liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart),
          systemImage: liked ? 'heart.fill' : 'heart',
          semanticLabel: 'Favorite',
          onPressed: () => setState(() {
            liked = !liked;
            taps++;
          }),
        ),
      ],
    ),
    const _Heading('Inputs'),
    GlassContainer(
      style: const GlassStyle(radius: 24),
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: ExcludeSemantics(child: Text('Notifications')),
              ),
              GlassSwitch(
                value: enabled,
                semanticLabel: 'Notifications',
                onChanged: (v) => setState(() => enabled = v),
              ),
            ],
          ),
          Container(
            height: .5,
            color: CupertinoColors.separator.resolveFrom(context),
          ),
          Row(
            children: [
              const Icon(CupertinoIcons.speaker_fill, size: 17),
              _space,
              Expanded(
                child: GlassSlider(
                  value: progress,
                  semanticLabel: 'Volume',
                  onChanged: (v) => setState(() => progress = v),
                ),
              ),
              SizedBox(
                width: 50,
                child: Text(
                  '${(progress * 100).round()}%',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    _gap,
    GlassSegmentedControl<int>(
      options: const [
        GlassOption(0, 'Day'),
        GlassOption(1, 'Week'),
        GlassOption(2, 'Month'),
      ],
      value: segment,
      onChanged: (v) => setState(() => segment = v),
    ),
    _gap,
    const GlassTextField(placeholder: 'Name'),
    _gap,
    Row(
      children: [
        const Expanded(child: Text('Photo quality')),
        Flexible(
          child: GlassPicker<int>(
            label: 'Photo quality',
            options: const [
              GlassOption(0, 'Original'),
              GlassOption(1, 'Balanced'),
              GlassOption(2, 'Compact'),
            ],
            value: quality,
            onChanged: (v) => setState(() => quality = v),
          ),
        ),
      ],
    ),
    _gap,
    GlassSearchBar(
      onChanged: (v) => setState(() => query = v),
      placeholder: 'Search',
    ),
    if (query.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text('Searching for “$query”'),
      ),
    const _Heading('Glass styles'),
    ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 134,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/boston.jpg', fit: BoxFit.cover),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  for (final (label, style) in const [
                    ('Regular', GlassStyle()),
                    ('Clear', GlassStyle(variant: GlassVariant.clear)),
                    ('Tinted', GlassStyle(tint: Color(0x7731bea1))),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: GlassContainer(
                          height: 78,
                          style: style,
                          interactive: true,
                          child: Center(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    const _Heading('Accessibility'),
    Row(
      children: [
        const Expanded(child: Text('Reduce transparency')),
        GlassSwitch(
          semanticLabel: 'Reduce transparency',
          value: GlassTheme.maybeOf(context)?.reduceTransparency ?? false,
          onChanged: widget.onOpaque,
        ),
      ],
    ),
    _gap,
    GlassButton(
      label: 'Compare switches',
      onPressed: () => Navigator.push(
        context,
        CupertinoPageRoute<void>(
          builder: (_) => const CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              middle: Text('Switch comparison'),
            ),
            child: Comparison(),
          ),
        ),
      ),
    ),
  ]);
}

class OverlaysPage extends StatefulWidget {
  const OverlaysPage({super.key});
  @override
  State<OverlaysPage> createState() => _OverlaysPageState();
}

class _OverlaysPageState extends State<OverlaysPage> {
  String status = 'No selection';
  int actions = 0;
  void result(String s) => setState(() {
    status = s;
    actions++;
  });
  List<GlassAction> get items => [
    GlassAction(
      label: 'Save',
      icon: const Icon(CupertinoIcons.bookmark),
      systemImage: 'bookmark',
      onPressed: () => result('Saved'),
    ),
    const GlassAction(
      label: 'Share',
      icon: Icon(CupertinoIcons.share),
      systemImage: 'square.and.arrow.up',
      onPressed: null,
    ),
    GlassAction(
      label: 'Delete',
      destructive: true,
      icon: const Icon(CupertinoIcons.delete),
      systemImage: 'trash',
      onPressed: () => result('Deleted'),
    ),
  ];
  @override
  Widget build(BuildContext context) => _Page('Overlays', [
    _Heading('Menus', detail: actions == 1 ? '1 action' : '$actions actions'),
    Row(
      children: [
        Expanded(
          child: GlassMenu(label: 'Open menu', actions: items),
        ),
        _space,
        Expanded(
          child: GlassContextMenu(label: 'Touch and hold', actions: items),
        ),
      ],
    ),
    const _Heading('Presentations'),
    Row(
      children: [
        Expanded(
          child: GlassPresentation.popover(
            label: 'Popover',
            title: 'Photo details',
            message: 'Coast · Original',
            actions: [items.first],
          ),
        ),
        _space,
        Expanded(
          child: GlassPresentation.sheet(
            label: 'Bottom sheet',
            title: 'Photo details',
            message: 'Coast · Original',
            actions: [items.first, items.last],
          ),
        ),
      ],
    ),
    _gap,
    GlassButton(
      label: 'Alert',
      prominent: true,
      onPressed: () async {
        final yes = await showGlassAlert(
          context: context,
          title: 'Remove photo?',
          message: 'This only changes the example.',
          confirmLabel: 'Remove',
          destructive: true,
        );
        if (mounted) result(yes ? 'Removed' : 'Canceled');
      },
    ),
    const SizedBox(height: 14),
    Center(
      child: Semantics(
        liveRegion: true,
        child: Text(
          status,
          style: TextStyle(
            fontSize: 15,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
      ),
    ),
    const _Heading('Navigation & toolbar'),
    ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 178,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/coast.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: GlassNavigationBar(
                title: 'Coast',
                onBack: () => result('Back'),
                actions: [items.first, items.last],
              ),
            ),
            Positioned(
              bottom: 10,
              right: 10,
              child: GlassToolbar(
                actions: [
                  GlassAction(
                    label: 'Zoom',
                    systemImage: 'plus.magnifyingglass',
                    icon: const Icon(CupertinoIcons.zoom_in),
                    onPressed: () => result('Zoom'),
                  ),
                  GlassAction(
                    label: 'Edit',
                    systemImage: 'pencil',
                    icon: const Icon(CupertinoIcons.pencil),
                    onPressed: () => result('Edit'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    const _Heading('Custom Flutter content'),
    Row(
      children: [
        Expanded(
          child: Builder(
            builder: (anchor) => GlassButton(
              label: 'Photo info',
              onPressed: () => showGlassPopover<void>(
                context: anchor,
                builder: (_) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/coast.jpg',
                      height: 144,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    const Padding(
                      padding: EdgeInsets.all(18),
                      child: Text('Coast · Original'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _space,
        Expanded(
          child: GlassButton(
            label: 'Photo list',
            onPressed: () => showGlassSheet<void>(
              context: context,
              builder: (ctx, scroll) => ListView.builder(
                controller: scroll,
                itemCount: 24,
                itemBuilder: (ctx, i) => CupertinoListTile(
                  title: Text('Photo ${i + 1}'),
                  leading: Image.asset('assets/coast.jpg', fit: BoxFit.cover),
                  onTap: () {
                    result('Photo ${i + 1}');
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  ]);
}
