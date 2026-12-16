import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

enum AppSwipeState { idle, processing, done }

/// Nút **trượt để xác nhận** (chống bấm nhầm cho hành động quan trọng):
/// - Chữ shimmer, nền tô theo thumb; kéo quá 85% → "tách" nhẹ (haptic) và thumb hút về cuối.
/// - Có [onConfirm] → thumb xoay chờ; `false`/exception → bật về. Thành công → dấu tick.
/// - VoiceOver: chạm hai lần để xác nhận (không vuốt được bằng screen reader).
class AppSwipeButton extends StatefulWidget {
  const AppSwipeButton({
    super.key,
    this.label = 'Trượt để xác nhận',
    this.onConfirm,
    this.onCompleted,
    this.onStateChanged,
    this.color = const Color(0xFF2563EB),
    this.doneColor = const Color(0xFF16A34A),
    this.height = 60,
    this.playSound = true,
    this.haptics = true,
  });

  final String label;

  /// Async work after the swipe (e.g. call the API). Null → succeeds immediately.
  final Future<bool> Function()? onConfirm;

  /// Called once the button reaches the done state.
  final VoidCallback? onCompleted;
  final ValueChanged<AppSwipeState>? onStateChanged;
  final Color color;
  final Color doneColor;
  final double height;
  final bool playSound;
  final bool haptics;

  @override
  State<AppSwipeButton> createState() => _AppSwipeButtonState();
}

class _AppSwipeButtonState extends State<AppSwipeButton>
    with SingleTickerProviderStateMixin {
  static const _pad = 4.0;
  static const _threshold = 0.85;

  late final AnimationController _pos = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  AppSwipeState _state = AppSwipeState.idle;
  bool _hitThreshold = false;

  double get _thumb => widget.height - _pad * 2;

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  void _setState(AppSwipeState s) {
    setState(() => _state = s);
    widget.onStateChanged?.call(s);
  }

  void _onDrag(DragUpdateDetails d, double travel) {
    if (_state != AppSwipeState.idle) return;
    _pos.value = (_pos.value + d.delta.dx / travel).clamp(0.0, 1.0);
    // Tick once when crossing the threshold, like a physical detent.
    final over = _pos.value >= _threshold;
    if (over != _hitThreshold) {
      _hitThreshold = over;
      if (over) {
        DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
      }
    }
  }

  void _onDragEnd(DragEndDetails d) {
    if (_state != AppSwipeState.idle) return;
    final flung = d.velocity.pixelsPerSecond.dx > 1200 && _pos.value > 0.5;
    if (_pos.value < _threshold && !flung) {
      _pos.animateTo(0, curve: Curves.easeOutBack);
      return;
    }
    _complete();
  }

  Future<void> _complete() async {
    if (_state != AppSwipeState.idle) return;
    await _pos.animateTo(1, curve: Curves.easeOutCubic);
    if (!mounted) return;
    DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
    _setState(AppSwipeState.processing);

    var ok = true;
    if (widget.onConfirm != null) {
      try {
        ok = await widget.onConfirm!();
      } catch (_) {
        ok = false;
      }
    }
    if (!mounted) return;
    if (!ok) {
      DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
      _setState(AppSwipeState.idle);
      _hitThreshold = false;
      _pos.animateTo(0, curve: Curves.easeOutBack);
      return;
    }
    _setState(AppSwipeState.done);
    DialogFeedback.play(DialogSound.success, enabled: widget.playSound);
    widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final accent =
        _state == AppSwipeState.done ? widget.doneColor : widget.color;
    return LayoutBuilder(
      builder: (context, c) {
        final travel = c.maxWidth - _thumb - _pad * 2;
        return AnimatedBuilder(
          animation: _pos,
          builder: (context, _) => _track(accent, travel),
        );
      },
    );
  }

  Widget _track(Color accent, double travel) {
    final p = _pos.value;
    final x = _pad + travel * p;
    return Semantics(
      label: widget.label,
      button: true,
      onTap: _state == AppSwipeState.idle ? _complete : null,
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(widget.height),
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            // Fill grows behind the thumb.
            Positioned(
              left: _pad,
              top: _pad,
              bottom: _pad,
              width: x - _pad + _thumb,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accent.withValues(alpha: 0.25),
                      accent.withValues(alpha: 0.55)
                    ],
                  ),
                  borderRadius: BorderRadius.circular(widget.height),
                ),
              ),
            ),
            Center(
              child: Opacity(
                opacity: (1 - p * 1.6).clamp(0.0, 1.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.label,
                      style:
                          TextStyle(color: accent, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.keyboard_double_arrow_right_rounded,
                        color: accent, size: 20),
                  ],
                )
                    .animate(onPlay: (c) => c.repeat())
                    .shimmer(duration: 1800.ms, color: Colors.white),
              ),
            ),
            Positioned(
              left: x,
              child: GestureDetector(
                onHorizontalDragUpdate: (d) => _onDrag(d, travel),
                onHorizontalDragEnd: _onDragEnd,
                child: Container(
                  width: _thumb,
                  height: _thumb,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: switch (_state) {
                      AppSwipeState.idle => const Icon(
                          Icons.arrow_forward_rounded,
                          key: ValueKey('arrow'),
                          color: Colors.white,
                        ),
                      AppSwipeState.processing => const SizedBox.square(
                          key: ValueKey('spin'),
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        ),
                      AppSwipeState.done => const Icon(
                          Icons.check_rounded,
                          key: ValueKey('done'),
                          color: Colors.white,
                          size: 28,
                        ),
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
