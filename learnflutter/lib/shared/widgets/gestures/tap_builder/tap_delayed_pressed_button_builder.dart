import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/gestures/tap_builder/src/tap_builder.dart';
import 'package:learnflutter/shared/widgets/gestures/tap_builder/src/tap_state.dart';

/// Nút giữ trạng thái pressed tối thiểu [minPressedDuration] — tap nhanh vẫn thấy rõ phản hồi.
class TapDelayedPressedButton extends StatelessWidget {
  const TapDelayedPressedButton({
    super.key,
    this.child,
    this.onPressed,
    this.minPressedDuration = const Duration(milliseconds: 500),
    this.padding,
    this.pressedColor = const Color(0xFF0AAF97),
    this.inactiveColor = Colors.grey,
    this.hoverColor,
    this.disabledColor = const Color(0xFFBDBDBD),
    this.isEnabled = true,
    this.borderRadius = 5,
    this.pressedScale = 1,
    this.colorDuration = const Duration(milliseconds: 150),
  });

  final Widget? child;
  final VoidCallback? onPressed;
  final Duration minPressedDuration;
  final EdgeInsetsGeometry? padding;
  final Color pressedColor;
  final Color inactiveColor;

  /// Màu khi hover chuột; mặc định pha giữa inactive và pressed.
  final Color? hoverColor;
  final Color disabledColor;
  final bool isEnabled;
  final double borderRadius;

  /// Tỉ lệ khi pressed (1 = không thu nhỏ).
  final double pressedScale;

  /// Thời gian chuyển màu. Trước đây dùng luôn [minPressedDuration] nên 1.2s thì đổi màu rất ì.
  final Duration colorDuration;

  @override
  Widget build(BuildContext context) {
    return TapBuilder(
      // null -> TapState.disabled; AbsorbPointer cũ chặn chạm nhưng state vẫn là inactive.
      onTap: isEnabled ? (onPressed ?? () {}) : null,
      minPressedDuration: minPressedDuration,
      hitTestBehavior: HitTestBehavior.translucent,
      builder: (context, state, isFocused) => AnimatedScale(
        duration: colorDuration,
        scale: state == TapState.pressed ? pressedScale : 1,
        child: AnimatedContainer(
          padding: padding ?? const EdgeInsets.symmetric(vertical: 14, horizontal: 28),
          duration: colorDuration,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: Colors.white.withValues(alpha: isFocused ? 0.4 : 0.0), width: 2),
            color: switch (state) {
              TapState.disabled => disabledColor,
              TapState.hover => hoverColor ?? Color.lerp(inactiveColor, pressedColor, 0.5)!,
              TapState.inactive => inactiveColor,
              TapState.pressed => pressedColor,
            },
          ),
          child: child,
        ),
      ),
    );
  }
}
