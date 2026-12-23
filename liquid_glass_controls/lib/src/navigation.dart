import 'package:flutter/cupertino.dart';
import 'platform.dart';
import 'theme.dart';
import 'buttons.dart';
import 'surface.dart';

@immutable
class GlassTab {
  const GlassTab({
    required this.label,
    required this.icon,
    this.systemImage,
    this.selectedIcon,
  });
  final String label;
  final String? systemImage;
  final Widget icon;
  final Widget? selectedIcon;
}

/// A floating tab strip. The parent owns destination content and navigation.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
    this.onReselect,
    this.activeColor,
  }) : assert(tabs.length >= 2),
       assert(index >= 0 && index < tabs.length);
  final List<GlassTab> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  final ValueChanged<int>? onReselect;
  final Color? activeColor;
  @override
  Widget build(BuildContext context) {
    void choose(int i) {
      if (i == index) {
        onReselect?.call(i);
      } else {
        onChanged(i);
      }
    }

    final accent =
        CupertinoDynamicColor.maybeResolve(activeColor, context) ??
        GlassTheme.accentOf(context);
    final n = tabs.length;
    final height =
        68 + (MediaQuery.textScalerOf(context).scale(11) - 11).clamp(0, 50);
    return SizedBox(
      height: height.toDouble(),
      child: AdaptiveControl(
        kind: 'tabs',
        native: tabs.every((t) => t.systemImage != null) && n <= 5,
        data: {
          'value': index,
          'motion': !MediaQuery.disableAnimationsOf(context),
          'items': [
            for (final t in tabs) {'label': t.label, 'symbol': t.systemImage},
          ],
          'tint': accent.toARGB32(),
        },
        onEvent: (e, v) {
          if (v is int && v >= 0 && v < n) choose(v);
        },
        fallback: GlassContainer(
          style: const GlassStyle(radius: 1000),
          padding: const EdgeInsets.all(5),
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth / n;
              return Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedPositionedDirectional(
                    start: index * w,
                    width: w,
                    top: 0,
                    bottom: 0,
                    curve: Curves.easeOutCubic,
                    duration: glassDuration(context),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: glassDark(context)
                            ? const Color(0x30ffffff)
                            : const Color(0x14000000),
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (int i = 0; i < n; i++)
                        Expanded(
                          child: ButtonFace(
                            label: tabs[i].label,
                            enabled: true,
                            action: () => choose(i),
                            selected: i == index,
                            child: SizedBox.expand(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconTheme.merge(
                                    data: IconThemeData(
                                      size: 23,
                                      color: i == index
                                          ? accent
                                          : CupertinoColors.label.resolveFrom(
                                              context,
                                            ),
                                    ),
                                    child: i == index
                                        ? (tabs[i].selectedIcon ?? tabs[i].icon)
                                        : tabs[i].icon,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tabs[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: i == index
                                          ? accent
                                          : CupertinoColors.label.resolveFrom(
                                              context,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A floating group of toolbar actions.
class GlassToolbar extends StatelessWidget {
  const GlassToolbar({super.key, required this.actions})
    : assert(actions.length > 0);
  final List<GlassAction> actions;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    width: 48.0 * actions.length,
    child: AdaptiveControl(
      kind: 'toolbar',
      native: actions.every((a) => a.native && a.systemImage != null),
      data: {
        'items': [for (final a in actions) a.configuration],
      },
      onEvent: (event, value) => performAction(actions, value),
      fallback: GlassContainer(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in actions)
              Expanded(child: ActionFace(action: action)),
          ],
        ),
      ),
    ),
  );
}

/// Insert below the top safe area. The route and the back action stay in Dart.
class GlassNavigationBar extends StatelessWidget {
  const GlassNavigationBar({
    super.key,
    required this.title,
    this.onBack,
    this.actions = const [],
    this.leading,
    this.trailing,
  });
  final String title;
  final VoidCallback? onBack;
  final List<GlassAction> actions;
  final Widget? leading, trailing;
  @override
  Widget build(BuildContext context) {
    final left =
        leading ??
        (onBack == null
            ? null
            : GlassIconButton(
                icon: const Icon(CupertinoIcons.back),
                semanticLabel: CupertinoLocalizations.of(
                  context,
                ).backButtonLabel,
                systemImage: 'chevron.backward',
                onPressed: onBack,
              ));
    final right =
        trailing ?? (actions.isEmpty ? null : GlassToolbar(actions: actions));
    return SizedBox(
      height: 52,
      child: NavigationToolbar(
        leading: left,
        trailing: right,
        centerMiddle: true,
        middle: Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: CupertinoColors.label.resolveFrom(context),
              fontWeight: FontWeight.w600,
              fontSize: 17,
            ),
          ),
        ),
      ),
    );
  }
}
