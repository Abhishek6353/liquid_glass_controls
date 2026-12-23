import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_controls/liquid_glass_controls.dart';
import 'pages.dart';
import 'gallery_artwork.dart';

const accent = Color(0xff007aff);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GalleryArtwork.loadManifest();
  runApp(const Gallery());
}

class Gallery extends StatefulWidget {
  const Gallery({super.key});
  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  GlassRenderer renderer =
      GlassRenderer.values[const int.fromEnvironment('MODE', defaultValue: 0)];
  bool? dark;
  bool opaque = false;

  Future<void> _changeTheme(bool value) async {
    setState(() => dark = value);
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      const channel = OptionalMethodChannel(
        'liquid_glass_controls_example/appearance',
      );
      await channel.invokeMethod<void>('setDark', value);
    }
  }

  @override
  Widget build(BuildContext context) => GlassTheme(
    renderer: renderer,
    accentColor: accent,
    reduceTransparency: opaque,
    child: CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        primaryColor: accent,
        brightness: dark == null
            ? null
            : dark!
            ? Brightness.dark
            : Brightness.light,
      ),
      home: Home(
        onMode: (r) => setState(() => renderer = r),
        onTheme: _changeTheme,
        onOpaque: (v) => setState(() => opaque = v),
      ),
    ),
  );
}

const tabs = [
  GlassTab(
    label: 'Showcase',
    icon: Icon(CupertinoIcons.square_stack_3d_up_fill),
    systemImage: 'square.stack.3d.up.fill',
  ),
  GlassTab(
    label: 'Controls',
    icon: Icon(CupertinoIcons.slider_horizontal_3),
    systemImage: 'slider.horizontal.3',
  ),
  GlassTab(
    label: 'Overlays',
    icon: Icon(CupertinoIcons.rectangle_on_rectangle),
    systemImage: 'rectangle.on.rectangle',
  ),
];

class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.onMode,
    required this.onTheme,
    required this.onOpaque,
  });
  final ValueChanged<GlassRenderer> onMode;
  final ValueChanged<bool> onTheme, onOpaque;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final visited = <int>{};
  int index = const int.fromEnvironment('PAGE', defaultValue: 0);
  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final mode = GlassTheme.rendererOf(context);
    visited.add(index);
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: GlassBackdropGroup(
        enabled: index == 0,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IndexedStack(
              index: index,
              sizing: StackFit.expand,
              children: [
                if (index == 0)
                  const MotionScene()
                else
                  const SizedBox.shrink(),
                if (visited.contains(1))
                  ControlsPage(onOpaque: widget.onOpaque)
                else
                  const SizedBox.shrink(),
                if (visited.contains(2))
                  const OverlaysPage()
                else
                  const SizedBox.shrink(),
              ],
            ),
            Positioned(
              top: top + 4,
              left: 18,
              right: 18,
              child: Row(
                children: [
                  Expanded(
                    child: GlassContainer(
                      height: 48,
                      style: const GlassStyle(radius: 26),
                      padding: const EdgeInsets.all(4),
                      child: CupertinoSlidingSegmentedControl<GlassRenderer>(
                        key: const ValueKey('renderer'),
                        groupValue: mode,
                        backgroundColor: const Color(0x00000000),
                        padding: EdgeInsets.zero,
                        children: const {
                          GlassRenderer.automatic: Text('Auto'),
                          GlassRenderer.flutter: Text('Shader'),
                          GlassRenderer.blur: Text('Blur'),
                        },
                        onValueChanged: (v) {
                          if (v != null) widget.onMode(v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GlassIconButton(
                    semanticLabel: dark ? 'Light mode' : 'Dark mode',
                    systemImage: dark ? 'sun.max.fill' : 'moon.fill',
                    icon: Icon(
                      dark
                          ? CupertinoIcons.sun_max_fill
                          : CupertinoIcons.moon_fill,
                    ),
                    onPressed: () => widget.onTheme(!dark),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: bottom + 6,
              child: GlassTabBar(
                index: index,
                tabs: tabs,
                onChanged: (i) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => index = i);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MotionScene extends StatefulWidget {
  const MotionScene({super.key});
  @override
  State<MotionScene> createState() => _MotionSceneState();
}

class _MotionSceneState extends State<MotionScene>
    with SingleTickerProviderStateMixin {
  final scroll = ScrollController();
  late final spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );
  bool expanded = true, playing = false, saved = false;
  double speed = .48;
  int count = 0;
  int run = 0;
  @override
  void initState() {
    super.initState();
    if (const bool.fromEnvironment('MOTION')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) play();
      });
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    spin.dispose();
    super.dispose();
  }

  void play() {
    setState(() => playing = !playing);
    run++;
    if (playing) {
      if (!MediaQuery.disableAnimationsOf(context)) spin.repeat();
      travel(run);
    } else {
      spin.stop();
      scroll.jumpTo(scroll.offset);
    }
  }

  Future<void> travel(int token) async {
    while (mounted && scroll.hasClients && token == run && playing) {
      final start = scroll.offset;
      final end = start >= scroll.position.maxScrollExtent - 1
          ? 0.0
          : scroll.position.maxScrollExtent;
      if ((end - start).abs() < 1) return;
      await scroll.animateTo(
        end,
        duration: Duration(
          milliseconds: ((end - start).abs() * 1000 / (55 + speed * 280))
              .round()
              .clamp(1, 1000000),
        ),
        curve: Curves.linear,
      );
      if (!mounted || run != token) return;
      if ((scroll.offset - end).abs() > 2) {
        spin.stop();
        setState(() => playing = false);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final h = MediaQuery.sizeOf(context).height;
    final compact = h - top - bottom < 500;
    return Stack(
      fit: StackFit.expand,
      children: [
        ListView.builder(
          controller: scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: 12,
          itemBuilder: (context, i) {
            const photos = ['coast', 'bay_bridge', 'boston', 'embarcadero'];
            Widget photo(int n) => GalleryArtwork(photos[n % photos.length]);
            if (i == 0) return SizedBox(height: h, child: photo(0));
            return SizedBox(
              height: h * .48,
              child: Row(
                children: [
                  Expanded(flex: 3, child: photo(i)),
                  Expanded(flex: 2, child: photo(i + 1)),
                ],
              ),
            );
          },
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x11000d24),
                  Color(0x3500112d),
                  Color(0x05000000),
                  Color(0x60051426),
                ],
                stops: [0, .27, .54, 1],
              ),
            ),
          ),
        ),
        if (!compact)
          Positioned(
            left: 24,
            top: top + 88,
            right: 24,
            child: IgnorePointer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Liquid Glass',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 39,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    playing
                        ? 'Moving through the gallery'
                        : 'Scroll the photos or press play.',
                    style: const TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 16,
                      shadows: [
                        Shadow(color: Color(0x40000000), blurRadius: 5),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        Positioned(
          left: 20,
          right: 20,
          bottom: bottom + 94,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GlassButtonGroup(
                    expanded: expanded,
                    actions: [
                      GlassAction(
                        label: expanded ? 'Collapse' : 'Expand',
                        icon: Icon(
                          expanded ? CupertinoIcons.minus : CupertinoIcons.add,
                        ),
                        systemImage: expanded ? 'minus' : 'plus',
                        onPressed: () => setState(() => expanded = !expanded),
                      ),
                      GlassAction(
                        label: saved ? 'Unsave' : 'Save',
                        icon: Icon(
                          saved
                              ? CupertinoIcons.heart_fill
                              : CupertinoIcons.heart,
                        ),
                        systemImage: saved ? 'heart.fill' : 'heart',
                        onPressed: () => setState(() => saved = !saved),
                      ),
                      GlassAction(
                        label: 'Next photo',
                        icon: const Icon(CupertinoIcons.forward_end),
                        systemImage: 'forward.end',
                        onPressed: () {
                          if (playing) play();
                          scroll.animateTo(
                            (scroll.offset + h * .48).clamp(
                              0,
                              scroll.position.maxScrollExtent,
                            ),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                          );
                        },
                      ),
                    ],
                  ),
                  GlassButton.custom(
                    width: 48,
                    semanticLabel: 'Avatar, $count taps',
                    onPressed: () => setState(() => count++),
                    child: RotationTransition(
                      turns: spin,
                      child: Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xffffba73), Color(0xffb93566)],
                          ),
                        ),
                        child: Text(
                          count == 0 ? 'A' : '$count',
                          style: const TextStyle(
                            color: CupertinoColors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GlassContainer(
                style: const GlassStyle(radius: 32),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    GlassButton(
                      label: playing ? 'Pause' : 'Play',
                      width: 110,
                      prominent: true,
                      onPressed: play,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: GlassSlider(
                        value: speed,
                        semanticLabel: 'Speed',
                        onChanged: (v) => setState(() => speed = v),
                        onChangeEnd: (_) {
                          if (playing) travel(++run);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
