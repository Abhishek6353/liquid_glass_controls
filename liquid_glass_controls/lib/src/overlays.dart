import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'buttons.dart';
import 'liquid.dart';
import 'platform.dart';
import 'surface.dart';
import 'theme.dart';

/// Present a confirmation and return true only for the affirmative action.
Future<bool> showGlassAlert({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'OK',
  String? cancelLabel,
  bool destructive = false,
}) async {
  final cancel =
      cancelLabel ?? CupertinoLocalizations.of(context).cancelButtonLabel;
  final dark = glassDark(context);
  if (GlassCapabilities.candidate(context) && await GlassCapabilities.probe()) {
    if (!context.mounted) return false;
    try {
      return await glassChannel.invokeMethod<bool>('alert', {
            'title': title,
            'message': message,
            'confirm': confirmLabel,
            'cancel': cancel,
            'destructive': destructive,
            'dark': dark,
          }) ??
          false;
    } on MissingPluginException {
      // Continue with the Flutter dialog when the plugin is absent.
    } on PlatformException catch (e) {
      if (e.code == 'busy') return false;
    }
  }
  if (!context.mounted) return false;
  return await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, false),
              child: GlassResponse(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(cancel),
                ),
              ),
            ),
            CupertinoDialogAction(
              isDestructiveAction: destructive,
              isDefaultAction: !destructive,
              onPressed: () => Navigator.pop(ctx, true),
              child: GlassResponse(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(confirmLabel),
                ),
              ),
            ),
          ],
        ),
      ) ??
      false;
}

Widget _inheritGlass(BuildContext context, Widget child) {
  final theme = GlassTheme.maybeOf(context);
  return GlassTheme(
    renderer: theme?.renderer ?? GlassRenderer.automatic,
    accentColor: theme?.accentColor,
    reduceTransparency: theme?.reduceTransparency ?? false,
    child: CupertinoTheme(data: CupertinoTheme.of(context), child: child),
  );
}

/// Opens a live Flutter child beside [context]. Recomputes the anchor as
/// the window changes. Pop the nearest navigator with a result to close.
Future<T?> showGlassPopover<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double width = 288,
}) async {
  final focus = FocusManager.instance.primaryFocus;
  final anchor = context.findRenderObject()! as RenderBox;
  final location = ValueNotifier<Rect>(
    anchor.localToGlobal(Offset.zero) & anchor.size,
  );
  final result = await showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: CupertinoLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x20000000),
    transitionDuration: glassDuration(context, 235),
    pageBuilder: (ctx, _, _) {
      if (!context.mounted) return const SizedBox.shrink();
      return _inheritGlass(
        context,
        LayoutBuilder(
          builder: (ctx, box) {
            final pad = MediaQuery.paddingOf(ctx);
            final keyboard = MediaQuery.viewInsetsOf(ctx).bottom;
            final size = Size(
              math.min(width, math.max(0, box.maxWidth - pad.horizontal - 24)),
              math.max(
                0,
                box.maxHeight - pad.top - math.max(pad.bottom, keyboard) - 24,
              ),
            );
            final bounds = Rect.fromLTWH(
              pad.left + 12,
              pad.top + 12,
              math.max(0, box.maxWidth - pad.horizontal - 24),
              size.height,
            );
            // Read the other render subtree only after its layout has finished.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (ctx.mounted && anchor.attached && anchor.hasSize) {
                location.value =
                    anchor.localToGlobal(Offset.zero) & anchor.size;
              }
            });
            return ValueListenableBuilder<Rect>(
              valueListenable: location,
              builder: (_, rect, child) => CustomSingleChildLayout(
                delegate: _AnchorLayout(rect, bounds, size),
                child: child,
              ),

              child: _LiquidEntrance(
                child: GlassContainer(
                  style: GlassStyle(
                    radius: 24,
                    tint: CupertinoColors.secondarySystemGroupedBackground
                        .resolveFrom(ctx)
                        .withValues(alpha: .68),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: SingleChildScrollView(
                      child: Builder(builder: builder),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    },
  );
  if (context.mounted && focus?.context != null && focus!.canRequestFocus) {
    focus.requestFocus();
  }
  return result;
}

class _AnchorLayout extends SingleChildLayoutDelegate {
  _AnchorLayout(this.rect, this.bounds, this.maximum);
  final Rect rect;
  final Rect bounds;
  final Size maximum;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        minWidth: maximum.width,
        maxWidth: maximum.width,
        maxHeight: maximum.height,
      );
  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = rect.center.dx - childSize.width / 2;
    final y = rect.bottom + childSize.height + 8 < bounds.bottom
        ? rect.bottom + 8
        : rect.top - 8 - childSize.height;
    return Offset(
      x.clamp(
        bounds.left,
        math.max(bounds.left, bounds.right - childSize.width),
      ),
      y.clamp(
        bounds.top,
        math.max(bounds.top, bounds.bottom - childSize.height),
      ),
    );
  }

  @override
  bool shouldRelayout(_AnchorLayout old) => true;
}

/// Use this for a custom Flutter sheet. Attach [scrollController] to the
/// primary scrollable so it can resize the sheet before scrolling content.
typedef GlassSheetBuilder =
    Widget Function(BuildContext context, ScrollController scrollController);

Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required GlassSheetBuilder builder,
  double initialHeight = .50,
  double maximumHeight = .94,
}) {
  assert(
    initialHeight > .2 && maximumHeight >= initialHeight && maximumHeight <= 1,
  );
  return showCupertinoModalPopup<T>(
    context: context,
    semanticsDismissible: true,
    builder: (ctx) {
      if (!context.mounted) return const SizedBox.shrink();
      return _inheritGlass(
        context,
        Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: SafeArea(
            bottom: false,
            child: NotificationListener<DraggableScrollableNotification>(
              onNotification: (n) {
                if (n.depth == 0 &&
                    n.extent <= n.minExtent + .001 &&
                    ModalRoute.of(ctx)?.isCurrent == true) {
                  Navigator.pop(ctx);
                }
                return false;
              },
              child: DraggableScrollableSheet(
                expand: false,
                minChildSize: .2,
                initialChildSize: initialHeight,
                maxChildSize: maximumHeight,
                snap: true,
                snapSizes: initialHeight < maximumHeight
                    ? [initialHeight]
                    : null,
                builder: (sheetContext, scroll) => Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: _LiquidEntrance(
                    sheet: true,
                    child: GlassContainer(
                      style: GlassStyle(
                        radius: 32,
                        tint: CupertinoColors.secondarySystemGroupedBackground
                            .resolveFrom(ctx)
                            .withValues(alpha: .68),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: SafeArea(
                          top: false,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                top: 20,
                                child: builder(sheetContext, scroll),
                              ),
                              const Positioned(
                                top: 8,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: DecoratedBox(
                                    decoration: ShapeDecoration(
                                      shape: StadiumBorder(),
                                      color: CupertinoColors.systemGrey,
                                    ),
                                    child: SizedBox(width: 36, height: 5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

Widget _menuItem(BuildContext context, GlassAction action, int index) {
  void select() {
    if (ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, index);
    }
  }

  final enabled = action.onPressed != null;
  // Own the accessibility action so disabled items cannot expose a tap
  // through the underlying Cupertino gesture recognizer.
  return Semantics(
    container: true,
    button: true,
    enabled: enabled,
    label: action.label,
    excludeSemantics: true,
    onTap: enabled ? select : null,
    child: GlassResponse(
      radius: 18,
      enabled: enabled,
      child: CupertinoButton(
        pressedOpacity: 1,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        onPressed: enabled ? select : null,
        child: Row(
          children: [
            Expanded(
              child: Text(
                action.label,
                style: TextStyle(
                  color: !enabled
                      ? CupertinoColors.inactiveGray
                      : action.destructive
                      ? CupertinoColors.systemRed.resolveFrom(context)
                      : CupertinoColors.label.resolveFrom(context),
                ),
              ),
            ),
            ?action.icon,
          ],
        ),
      ),
    ),
  );
}

Future<void> _openMenu(BuildContext context, List<GlassAction> actions) async {
  final selection = await showGlassPopover<int>(
    context: context,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < actions.length; i++)
            _menuItem(ctx, actions[i], i),
        ],
      ),
    ),
  );
  if (context.mounted) performAction(actions, selection);
}

class GlassMenu extends StatelessWidget {
  const GlassMenu({
    super.key,
    required this.label,
    required this.actions,
    this.child,
  });
  final String label;
  final List<GlassAction> actions;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    void open() => _openMenu(context, actions);
    if (child != null) {
      return Semantics(
        container: true,
        button: true,
        label: label,
        enabled: actions.isNotEmpty,
        excludeSemantics: true,
        onTap: actions.isEmpty ? null : open,
        child: GestureDetector(
          onTap: actions.isEmpty ? null : open,
          child: GlassResponse(enabled: actions.isNotEmpty, child: child!),
        ),
      );
    }
    return SizedBox(
      height: 52,
      child: AdaptiveControl(
        kind: 'menu',
        native: actions.every((a) => a.native),
        data: {
          'label': label,
          'items': [for (final a in actions) a.configuration],
        },
        onEvent: (key, v) => performAction(actions, v),
        fallback: GlassButton(
          label: label,
          onPressed: actions.isEmpty ? null : open,
        ),
      ),
    );
  }
}

class GlassContextMenu extends StatelessWidget {
  const GlassContextMenu({
    super.key,
    required this.label,
    required this.actions,
    this.child,
  });
  final String label;
  final List<GlassAction> actions;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    void open() => _openMenu(context, actions);
    final fallback = Semantics(
      container: true,
      button: true,
      label: label,
      enabled: actions.isNotEmpty,
      excludeSemantics: true,
      onLongPress: actions.isEmpty ? null : open,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: actions.isEmpty ? null : open,
        child: GlassResponse(
          enabled: actions.isNotEmpty,
          child:
              child ??
              GlassContainer(height: 48, child: Center(child: Text(label))),
        ),
      ),
    );
    if (child != null) return fallback;
    return SizedBox(
      height: 52,
      child: AdaptiveControl(
        kind: 'context',
        eager: true,
        native: actions.every((a) => a.native) && actions.isNotEmpty,
        data: {
          'label': label,
          'items': [for (final a in actions) a.configuration],
        },
        onEvent: (key, v) => performAction(actions, v),
        fallback: fallback,
      ),
    );
  }
}

/// A structured popover or sheet with native presentation where available.
class GlassPresentation extends StatelessWidget {
  const GlassPresentation.popover({
    super.key,
    required this.label,
    required this.title,
    required this.message,
    this.actions = const [],
    this.onDismiss,
  }) : _sheet = false;
  const GlassPresentation.sheet({
    super.key,
    required this.label,
    required this.title,
    required this.message,
    this.actions = const [],
    this.onDismiss,
  }) : _sheet = true;
  final String label, title, message;
  final List<GlassAction> actions;
  final VoidCallback? onDismiss;
  final bool _sheet;
  @override
  Widget build(BuildContext context) {
    Widget contents(BuildContext ctx, ScrollController? scroll) {
      final body = [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
        ),
        const SizedBox(height: 12),
        Text(message),
        const SizedBox(height: 18),
        for (int i = 0; i < actions.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassButton(
              label: actions[i].label,
              tint: actions[i].destructive ? CupertinoColors.systemRed : null,
              onPressed: actions[i].onPressed == null
                  ? null
                  : () {
                      if (ModalRoute.of(ctx)?.isCurrent == true) {
                        Navigator.pop(ctx, i);
                      }
                    },
            ),
          ),
      ];
      return scroll == null
          ? Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: body,
              ),
            )
          : ListView(
              controller: scroll,
              padding: const EdgeInsets.all(24),
              children: body,
            );
    }

    Future<void> open() async {
      final result = _sheet
          ? await showGlassSheet<int>(context: context, builder: contents)
          : await showGlassPopover<int>(
              context: context,
              builder: (ctx) => contents(ctx, null),
            );
      if (!context.mounted) return;
      performAction(actions, result);
      onDismiss?.call();
    }

    return SizedBox(
      height: 52,
      child: AdaptiveControl(
        kind: _sheet ? 'sheet' : 'popover',
        data: {
          'label': label,
          'title': title,
          'message': message,
          'items': [for (final a in actions) a.configuration],
        },
        onEvent: (key, v) {
          if (key == 'activate') performAction(actions, v);
          if (key == 'dismiss') onDismiss?.call();
        },
        fallback: GlassButton(label: label, onPressed: open),
      ),
    );
  }
}

/// The popover expands in place. A sheet settles from the bottom,
/// while the platform route still manages dismissal and accessibility.
class _LiquidEntrance extends StatelessWidget {
  const _LiquidEntrance({required this.child, this.sheet = false});
  final Widget child;
  final bool sheet;
  @override
  Widget build(BuildContext context) {
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return ScaleTransition(
      alignment: sheet ? Alignment.bottomCenter : Alignment.center,
      scale: animation
          .drive(CurveTween(curve: Curves.easeOutBack))
          .drive(Tween(begin: sheet ? .92 : .78, end: 1.0)),
      child: child,
    );
  }
}
