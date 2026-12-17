import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

/// Nút phải **nhấn giữ** đủ [duration] mới kích hoạt — dùng cho hành động nguy hiểm.
/// Nền tô dần theo thời gian giữ; thả sớm → lùi về.
class HoldToConfirmButton extends StatefulWidget {
  const HoldToConfirmButton({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.color = const Color(0xFFDC2626),
    this.duration = const Duration(milliseconds: 1000),
    this.haptics = true,
  });

  final String label;
  final VoidCallback onConfirmed;
  final Color color;
  final Duration duration;
  final bool haptics;

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
        widget.onConfirmed();
      }
    });

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  void _start() {
    DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
    _hold.forward();
  }

  void _cancel() {
    if (_hold.isCompleted) return;
    _hold.animateBack(0, duration: const Duration(milliseconds: 250));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.label}. Nhấn giữ để xác nhận',
      // Screen readers can't time a hold — a double-tap confirms directly.
      onTap: widget.onConfirmed,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _start(),
        onTapUp: (_) => _cancel(),
        onTapCancel: _cancel,
        child: AnimatedBuilder(
          animation: _hold,
          builder: (_, __) => Container(
            height: 50,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: widget.color.withValues(alpha: 0.5)),
            ),
            child: Stack(
              children: [
                FractionallySizedBox(
                  widthFactor: _hold.value,
                  heightFactor: 1,
                  child: ColoredBox(color: widget.color),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: 18,
                          color: Color.lerp(
                              widget.color, Colors.white, _hold.value),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _hold.value > 0 ? 'Giữ để xác nhận…' : widget.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color.lerp(
                                  widget.color, Colors.white, _hold.value),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
