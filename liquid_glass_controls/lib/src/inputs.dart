import 'package:flutter/cupertino.dart';
import 'theme.dart';
import 'platform.dart';
import 'surface.dart';
import 'buttons.dart';
import 'liquid.dart';
import 'selection.dart';

@immutable
class GlassOption<T extends Object> {
  const GlassOption(this.value, this.label, {this.enabled = true});
  final T value;
  final String label;
  final bool enabled;
  Map<String, Object> get config => {'label': label, 'enabled': enabled};
}

class GlassSegmentedControl<T extends Object> extends StatelessWidget {
  const GlassSegmentedControl({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  }) : assert(options.length > 1);
  final List<GlassOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;
  @override
  Widget build(BuildContext context) {
    final index = options.indexWhere((o) => o.value == value);
    assert(
      index >= 0 &&
          options.map((o) => o.value).toSet().length == options.length,
    );
    void choose(T? next) {
      if (next != null &&
          next != value &&
          options.any((o) => o.value == next && o.enabled)) {
        onChanged?.call(next);
      }
    }

    return SizedBox(
      height: (MediaQuery.textScalerOf(context).scale(15) + 22)
          .clamp(44, 150)
          .toDouble(),
      child: AdaptiveControl(
        kind: 'segments',
        data: {
          'items': [for (final o in options) o.config],
          'value': index,
          'enabled': onChanged != null,
        },
        eager: onChanged != null,
        onEvent: (e, i) {
          if (i is int && i >= 0 && i < options.length) {
            choose(options[i].value);
          }
        },
        fallback: GlassContainer(
          style: GlassStyle(
            radius: 18,
            shadow: false,
            tint: CupertinoColors.systemGrey4
                .resolveFrom(context)
                .withValues(alpha: .50),
          ),
          padding: const EdgeInsets.all(4),
          child: LiquidSelection(
            index: index,
            segmented: true,
            enabled: [for (final o in options) o.enabled && onChanged != null],
            onSelect: (i) => choose(options[i].value),
            children: [
              for (final o in options)
                Expanded(
                  child: ButtonFace(
                    enabled: o.enabled && onChanged != null,
                    respond: false,
                    selected: o.value == value,
                    label: o.label,
                    action: o.enabled && onChanged != null
                        ? () => choose(o.value)
                        : null,
                    child: SizedBox.expand(
                      child: Center(
                        child: Text(
                          o.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: o.value == value
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: CupertinoColors.label.resolveFrom(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A menu picker. The Flutter path uses an action sheet on compact devices.
class GlassPicker<T extends Object> extends StatelessWidget {
  const GlassPicker({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.label,
  }) : assert(options.length > 0);
  final List<GlassOption<T>> options;
  final String label;
  final T value;
  final ValueChanged<T>? onChanged;
  @override
  Widget build(BuildContext context) {
    final index = options.indexWhere((o) => o.value == value);
    assert(
      index >= 0 &&
          options.map((o) => o.value).toSet().length == options.length,
    );
    void choose(int i) {
      if (i >= 0 && i < options.length && options[i].enabled && i != index) {
        onChanged?.call(options[i].value);
      }
    }

    Future<void> show() async {
      final result = await showCupertinoModalPopup<int>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: Text(label),
          actions: [
            for (int i = 0; i < options.length; i++)
              if (options[i].enabled)
                CupertinoActionSheetAction(
                  isDefaultAction: i == index,
                  onPressed: () => Navigator.pop(ctx, i),
                  child: GlassResponse(
                    child: Center(child: Text(options[i].label)),
                  ),
                )
              else
                Semantics(
                  enabled: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      options[i].label,
                      style: const TextStyle(
                        color: CupertinoColors.inactiveGray,
                      ),
                    ),
                  ),
                ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx),
            child: GlassResponse(
              child: Center(
                child: Text(CupertinoLocalizations.of(ctx).cancelButtonLabel),
              ),
            ),
          ),
        ),
      );
      if (context.mounted && result != null) choose(result);
    }

    return SizedBox(
      height: 52,
      child: AdaptiveControl(
        kind: 'picker',
        data: {
          'label': label,
          'items': [for (final o in options) o.config],
          'value': index,
          'enabled': onChanged != null,
        },
        onEvent: (e, i) {
          if (i is int) choose(i);
        },
        fallback: GlassButton.custom(
          semanticLabel: '$label, ${options[index].label}',
          onPressed: onChanged == null ? null : show,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    options[index].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(CupertinoIcons.chevron_up_chevron_down, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A native field by default. Supplying a Flutter controller or focus node
/// preserves IME composition, selection and focus inside Flutter.
class GlassTextField extends StatefulWidget {
  const GlassTextField({
    super.key,
    this.placeholder,
    this.initialValue,
    this.onChanged,
    this.onSubmitted,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.autofocus = false,
    this.prefix,
    this.suffix,
    this.obscureText = false,
  }) : assert(initialValue == null || controller == null),
       search = false,
       onCancel = null;
  const GlassTextField.search({
    super.key,
    this.placeholder = 'Search',
    this.initialValue,
    this.onChanged,
    this.onSubmitted,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.onCancel,
    this.autofocus = false,
  }) : assert(initialValue == null || controller == null),
       search = true,
       prefix = null,
       suffix = null,
       obscureText = false;
  final String? placeholder, initialValue;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool enabled, search, autofocus, obscureText;
  final Widget? prefix, suffix;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onCancel;
  @override
  State<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<GlassTextField> {
  late final TextEditingController _internal = TextEditingController(
    text: widget.initialValue,
  );
  final _focus = FocusNode();
  TextEditingController get _controller => widget.controller ?? _internal;
  FocusNode get _node => widget.focusNode ?? _focus;
  @override
  void didUpdateWidget(GlassTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null && oldWidget.controller != null) {
      _internal.value = oldWidget.controller!.value;
    }
  }

  @override
  void dispose() {
    _internal.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _cancel() {
    if (_controller.text.isNotEmpty) {
      _controller.clear();
      widget.onChanged?.call('');
    }
    _node.unfocus();
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final search = widget.search;
    final field = GlassResponse(
      stable: true,
      enabled: widget.enabled,
      child: GlassContainer(
        style: const GlassStyle(radius: 1000),
        height: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: CupertinoTextField(
          controller: _controller,
          focusNode: _node,
          autofocus: widget.autofocus,
          enabled: widget.enabled,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
          decoration: null,
          placeholder: widget.placeholder,
          obscureText: widget.obscureText,
          prefix: search
              ? const Icon(
                  CupertinoIcons.search,
                  size: 20,
                  color: CupertinoColors.secondaryLabel,
                )
              : widget.prefix,
          suffix: widget.suffix,
          clearButtonMode: widget.suffix != null
              ? OverlayVisibilityMode.never
              : OverlayVisibilityMode.editing,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          textInputAction: search
              ? TextInputAction.search
              : TextInputAction.done,
        ),
      ),
    );
    return SizedBox(
      height: (MediaQuery.textScalerOf(context).scale(17) + 27)
          .clamp(48, 160)
          .toDouble(),
      child: AdaptiveControl(
        kind: search ? 'search' : 'field',
        native:
            widget.controller == null &&
            widget.focusNode == null &&
            widget.prefix == null &&
            widget.suffix == null &&
            !widget.autofocus &&
            !widget.obscureText,
        data: {
          'enabled': widget.enabled,
          'placeholder': widget.placeholder,
          'text': _controller.text,
        },
        onEvent: (key, value) {
          if (!widget.enabled) return;
          if (key == 'edit' && value is String && _controller.text != value) {
            _controller.value = TextEditingValue(
              text: value,
              selection: TextSelection.collapsed(offset: value.length),
            );
            widget.onChanged?.call(value);
          }
          if (key == 'submit' && value is String) {
            widget.onSubmitted?.call(value);
          }
          if (key == 'cancel') _cancel();
        },
        fallback: search
            ? ListenableBuilder(
                listenable: _node,
                builder: (context, _) => Row(
                  children: [
                    Expanded(child: field),
                    if (_node.hasFocus)
                      CupertinoButton(
                        padding: const EdgeInsetsDirectional.only(start: 10),
                        onPressed: _cancel,
                        child: GlassResponse(
                          child: Text(
                            CupertinoLocalizations.of(
                              context,
                            ).cancelButtonLabel,
                          ),
                        ),
                      ),
                  ],
                ),
              )
            : field,
      ),
    );
  }
}

class GlassSearchBar extends StatelessWidget {
  const GlassSearchBar({
    super.key,
    this.placeholder = 'Search',
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onCancel,
    this.enabled = true,
    this.autofocus = false,
  });
  final String placeholder;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onCancel;
  final bool enabled, autofocus;
  @override
  Widget build(BuildContext context) => GlassTextField.search(
    placeholder: placeholder,
    controller: controller,
    focusNode: focusNode,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    onCancel: onCancel,
    enabled: enabled,
    autofocus: autofocus,
  );
}
