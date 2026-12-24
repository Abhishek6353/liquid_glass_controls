import 'package:flutter/cupertino.dart';
import 'platform.dart';
import 'group.dart';
import 'liquid.dart';
import 'surface.dart';
import 'theme.dart';

/// A label, optional cross-platform icon, optional SF Symbol, and one action.
/// A null callback disables this item.
@immutable
class GlassAction {
  const GlassAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.systemImage,
    this.destructive = false,
  });
  final String label;
  final Widget? icon;
  final String? systemImage;
  final VoidCallback? onPressed;
  final bool destructive;

  Map<String, Object?> get configuration => {
    'label': label,
    'symbol': systemImage,
    'enabled': onPressed != null,
    'destructive': destructive,
  };
  bool get native => icon == null || systemImage != null;
}

void performAction(List<GlassAction> actions, Object? index) {
  if (index is int && index >= 0 && index < actions.length) {
    actions[index].onPressed?.call();
  }
}

class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required String this.label,
    required this.onPressed,
    this.prominent = false,
    this.tint,
    this.height = 48,
    this.width,
    this.style = const GlassStyle(radius: 1000),
  }) : child = null,
       semanticLabel = null;
  const GlassButton.custom({
    super.key,
    required Widget this.child,
    required this.onPressed,
    this.semanticLabel,
    this.prominent = false,
    this.tint,
    this.height = 48,
    this.width,
    this.style = const GlassStyle(radius: 1000),
  }) : label = null;
  final String? label, semanticLabel;
  final Widget? child;
  final VoidCallback? onPressed;
  final bool prominent;
  final Color? tint;
  final double height;
  final double? width;
  final GlassStyle style;
  @override
  Widget build(BuildContext context) {
    final accent =
        CupertinoDynamicColor.maybeResolve(tint, context) ??
        GlassTheme.accentOf(context);
    final scaled = MediaQuery.textScalerOf(context).scale(17);
    final h = height
        .clamp((scaled + 22).clamp(44, 1000), double.infinity)
        .toDouble();
    final textStyle = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: prominent
          ? CupertinoColors.white
          : CupertinoDynamicColor.resolve(
              tint ?? CupertinoColors.label,
              context,
            ),
    );
    final title = label;
    final content =
        child ??
        Text(
          title!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle,
        );
    final flutter = ButtonFace(
      enabled: onPressed != null,
      action: onPressed,
      label: semanticLabel ?? title,
      radius: style.radius,
      child: GlassContainer(
        height: h,
        width: title != null ? double.infinity : width,
        style: GlassStyle(
          radius: style.radius,
          variant: style.variant,
          tint: prominent ? accent : style.tint,
          shadow: style.shadow,
          blur: style.blur,
          refraction: style.refraction,
        ),
        padding: EdgeInsets.symmetric(horizontal: child == null ? 20 : 0),
        child: Center(widthFactor: 1, child: content),
      ),
    );
    if (title == null) return flutter;
    final painter = TextPainter(
      text: TextSpan(text: title, style: textStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final natural = painter.width.ceilToDouble() + 50;
    painter.dispose();
    return SizedBox(
      height: h,
      width: width ?? natural,
      child: AdaptiveControl(
        kind: 'button',
        native:
            style.variant == GlassVariant.regular &&
            style.tint == null &&
            style.radius >= h / 2 &&
            style.blur == 10 &&
            style.refraction == 1 &&
            style.shadow,
        data: {
          'label': title,
          'enabled': onPressed != null,
          'prominent': prominent,
          'tint': tint == null ? null : accent.toARGB32(),
        },
        onEvent: (key, _) {
          if (key == 'activate') onPressed?.call();
        },
        fallback: flutter,
      ),
    );
  }
}

class ButtonFace extends StatelessWidget {
  const ButtonFace({
    super.key,
    required this.child,
    required this.action,
    required this.enabled,
    this.label,
    this.selected,
    this.radius = 1000,
    this.respond = true,
  });
  final VoidCallback? action;
  final bool enabled;
  final String? label;
  final bool? selected;
  final double radius;
  final bool respond;
  final Widget child;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: label,
    enabled: enabled,
    selected: selected,
    excludeSemantics: label != null,
    onTap: label != null ? action : null,
    child: CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: action,
      pressedOpacity: 1,
      child: Opacity(
        opacity: enabled ? 1 : .45,
        child: respond
            ? GlassResponse(enabled: enabled, radius: radius, child: child)
            : child,
      ),
    ),
  );
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.systemImage,
    this.size = 48,
    this.tint,
  });
  final Widget icon;
  final String semanticLabel;
  final String? systemImage;
  final VoidCallback? onPressed;
  final double size;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final side = size < 44 ? 44.0 : size;
    return SizedBox.square(
      dimension: side,
      child: AdaptiveControl(
        kind: 'icon',
        native: systemImage != null,
        data: {
          'label': semanticLabel,
          'symbol': systemImage,
          'enabled': onPressed != null,
          'tint': CupertinoDynamicColor.maybeResolve(tint, context)?.toARGB32(),
        },
        onEvent: (e, _) {
          if (e == 'activate') onPressed?.call();
        },
        fallback: GlassButton.custom(
          height: side,
          width: side,
          semanticLabel: semanticLabel,
          onPressed: onPressed,
          child: IconTheme.merge(
            data: IconThemeData(
              color: CupertinoDynamicColor.resolve(
                tint ?? CupertinoColors.label,
                context,
              ),
              size: 21,
            ),
            child: icon,
          ),
        ),
      ),
    );
  }
}

/// The first action stays visible while the remaining actions merge into it.
class GlassButtonGroup extends StatelessWidget {
  const GlassButtonGroup({
    super.key,
    required this.actions,
    this.expanded = true,
    this.spacing = 8,
  }) : assert(actions.length > 0),
       assert(spacing >= 0);
  final List<GlassAction> actions;
  final bool expanded;
  final double spacing;
  @override
  Widget build(BuildContext context) {
    final width = 48.0 * actions.length + spacing * (actions.length - 1);
    return SizedBox(
      width: width,
      height: 52,
      child: AdaptiveControl(
        kind: 'group',
        native: actions.every((a) => a.native && a.systemImage != null),
        data: {
          'items': actions.map((a) => a.configuration).toList(),
          'expanded': expanded,
          'spacing': spacing,
          'motion': !MediaQuery.disableAnimationsOf(context),
        },
        onEvent: (e, i) {
          if (e == 'activate') performAction(actions, i);
        },
        fallback: GlassGroup(
          expanded: expanded,
          spacing: spacing,
          children: [for (final action in actions) ActionFace(action: action)],
        ),
      ),
    );
  }
}

class ActionFace extends StatelessWidget {
  const ActionFace({super.key, required this.action});
  final GlassAction action;
  @override
  Widget build(BuildContext context) => ButtonFace(
    action: action.onPressed,
    enabled: action.onPressed != null,
    label: action.label,
    child: SizedBox.square(
      dimension: 48,
      child: Center(
        child: IconTheme.merge(
          data: IconThemeData(
            size: 21,
            color: CupertinoDynamicColor.resolve(
              action.destructive
                  ? CupertinoColors.systemRed
                  : CupertinoColors.label,
              context,
            ),
          ),
          child:
              action.icon ??
              Text(action.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    ),
  );
}
