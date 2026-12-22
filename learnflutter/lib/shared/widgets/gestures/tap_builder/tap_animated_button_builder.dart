import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/core/utils/device_dimension.dart';
import 'package:learnflutter/core/utils/extension/extension_context.dart';
import 'package:learnflutter/shared/widgets/gestures/tap_builder/src/animated_tap_builder.dart';
import 'package:learnflutter/shared/widgets/gestures/tap_builder/src/tap_state.dart';

/// Mức rung khi tap.
enum TapHaptic { none, selection, light, medium, heavy }

/// Nút 3D: nghiêng theo điểm chạm, thu nhỏ khi nhấn, glow toả ra từ ngón tay.
class AnimatedTapButtonBuilder extends StatelessWidget {
  const AnimatedTapButtonBuilder({
    super.key,
    this.child,
    this.onTap,
    this.padding,
    this.onLongPress,
    this.isEnabled = true,
    this.background,
    this.borderRadius = 5,
    this.tilt = 0.2,
    this.pressedScale = 0.94,
    this.glowColor,
    this.glow = true,
    this.haptic = TapHaptic.medium,
    this.duration = const Duration(milliseconds: 200),
    this.curve = Curves.easeOutCubic,
    this.minPressedDuration = const Duration(milliseconds: 120),
  });

  final Widget? child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? padding;
  final bool isEnabled;
  final Color? background;
  final double borderRadius;

  /// Góc nghiêng tối đa (radian) theo vị trí chạm. 0 = không nghiêng.
  final double tilt;

  /// Tỉ lệ khi đang nhấn (1 = không thu nhỏ).
  final double pressedScale;

  /// Màu glow; mặc định primary của theme.
  final Color? glowColor;
  final bool glow;
  final TapHaptic haptic;
  final Duration duration;
  final Curve curve;

  /// Giữ pressed tối thiểu: tap nhanh (~50ms) vẫn chạy đủ animation lún xuống.
  final Duration? minPressedDuration;

  void _vibrate() => switch (haptic) {
        TapHaptic.none => null,
        TapHaptic.selection => HapticFeedback.selectionClick(),
        TapHaptic.light => HapticFeedback.lightImpact(),
        TapHaptic.medium => HapticFeedback.mediumImpact(),
        TapHaptic.heavy => HapticFeedback.heavyImpact(),
      };

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final glowTint = glowColor ?? context.colorScheme.primary;
    // onTap/onLongPress = null -> TapBuilder tự vào TapState.disabled (semantics + cursor đúng),
    // thay vì AbsorbPointer chỉ chặn chạm như trước.
    return AnimatedOpacity(
      duration: duration,
      opacity: isEnabled ? 1 : 0.45,
      child: AnimatedTapBuilder(
        minPressedDuration: minPressedDuration,
        onLongPress: isEnabled ? onLongPress : null,
        onTap: isEnabled && onTap != null
            ? () {
                _vibrate();
                onTap!();
              }
            : null,
        builder: (context, state, isFocused, cursorLocation, cursorAlignment) {
          final pressed = state == TapState.pressed;
          final tiltAt = pressed ? Alignment(-cursorAlignment.x, -cursorAlignment.y) : Alignment.center;
          return AnimatedContainer(
            duration: duration,
            curve: curve,
            transformAlignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015) // perspective, thiếu dòng này nghiêng nhìn như méo phẳng
              ..rotateX(-tiltAt.y * tilt)
              ..rotateY(tiltAt.x * tilt)
              ..scale(pressed ? pressedScale : 1.0),
            decoration: BoxDecoration(
              borderRadius: radius,
              color: background ?? context.colorScheme.primaryContainer,
              border: isFocused ? Border.all(color: glowTint, width: 2) : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: pressed ? 0.12 : 0.2),
                  blurRadius: pressed ? 4 : 10,
                  offset: Offset(0, pressed ? 1 : 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  // Glow = gradient tròn tại điểm chạm (rẻ hơn BoxShadow blur 200 cũ).
                  if (glow)
                    Positioned.fill(
                      child: AnimatedOpacity(
                        duration: duration,
                        opacity: pressed ? 1 : 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: cursorAlignment,
                              radius: 1.2,
                              colors: [glowTint.withValues(alpha: 0.45), glowTint.withValues(alpha: 0)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: padding ?? EdgeInsets.all(DeviceDimension.padding / 2),
                    child: child,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
