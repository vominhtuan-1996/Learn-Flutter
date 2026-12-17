import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/core/global/func_global.dart';
import 'package:learnflutter/app/theme/app_text_style.dart';
import 'package:learnflutter/shared/widgets/gestures/tap.dart';

enum _ButtonType { primary, secondary, outline, text }

class AppButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool enable;
  final Widget? icon;
  final double? width;
  final _ButtonType _type;

  const AppButton._({
    required this.label,
    required _ButtonType type,
    this.onTap,
    this.isLoading = false,
    this.enable = true,
    this.icon,
    this.width,
  }) : _type = type;

  factory AppButton.primary({
    required String label,
    VoidCallback? onTap,
    bool isLoading = false,
    bool enable = true,
    Widget? icon,
    double? width,
  }) =>
      AppButton._(
        label: label,
        type: _ButtonType.primary,
        onTap: onTap,
        isLoading: isLoading,
        enable: enable,
        icon: icon,
        width: width,
      );

  factory AppButton.secondary({
    required String label,
    VoidCallback? onTap,
    bool isLoading = false,
    bool enable = true,
    Widget? icon,
    double? width,
  }) =>
      AppButton._(
        label: label,
        type: _ButtonType.secondary,
        onTap: onTap,
        isLoading: isLoading,
        enable: enable,
        icon: icon,
        width: width,
      );

  factory AppButton.outline({
    required String label,
    VoidCallback? onTap,
    bool isLoading = false,
    bool enable = true,
    Widget? icon,
    double? width,
  }) =>
      AppButton._(
        label: label,
        type: _ButtonType.outline,
        onTap: onTap,
        isLoading: isLoading,
        enable: enable,
        icon: icon,
        width: width,
      );

  factory AppButton.text({
    required String label,
    VoidCallback? onTap,
    bool isLoading = false,
    bool enable = true,
    Widget? icon,
    double? width,
  }) =>
      AppButton._(
        label: label,
        type: _ButtonType.text,
        onTap: onTap,
        isLoading: isLoading,
        enable: enable,
        icon: icon,
        width: width,
      );

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    // Theme tokens instead of fixed AppColors → follows the user's theme / dark mode.
    final colors = getThemeBloc(context).state.tokens.colors;
    final (bg, fg, border) = switch (widget._type) {
      _ButtonType.primary => (colors.primary, colors.onPrimary, null),
      _ButtonType.secondary => (
          colors.primary.withValues(alpha: 0.12),
          colors.primary,
          null
        ),
      _ButtonType.outline => (
          Colors.transparent,
          colors.primary,
          Border.all(color: colors.primary, width: 1.5),
        ),
      _ButtonType.text => (Colors.transparent, colors.primary, null),
    };
    final isActive = widget.enable && !widget.isLoading;

    return Semantics(
      button: true,
      enabled: isActive,
      label: widget.label,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: isActive ? (_) => setState(() => _pressed = true) : null,
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 100),
          child: Tap(
            onTap: isActive
                ? () {
                    HapticFeedback.lightImpact();
                    widget.onTap?.call();
                  }
                : null,
            enable: isActive,
            child: AnimatedOpacity(
              opacity: widget.enable ? 1.0 : 0.5,
              duration: const Duration(milliseconds: 200),
              child: Container(
                width: widget.width,
                height: 48,
                decoration: BoxDecoration(
                  color: bg,
                  border: border,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: widget.isLoading
                        ? SizedBox(
                            key: const ValueKey('loading'),
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: fg),
                          )
                        : Row(
                            key: const ValueKey('label'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.icon != null) ...[
                                widget.icon!,
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Text(
                                  widget.label,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.textStyleManrope(
                                      fg, 16, FontWeight.w600),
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
    );
  }
}
