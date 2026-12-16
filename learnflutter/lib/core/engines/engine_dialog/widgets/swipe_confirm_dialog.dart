import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

/// Dialog xác nhận thanh toán bằng thao tác **trượt** (chống bấm nhầm):
/// - Tóm tắt số tiền + chi tiết, thanh trượt có chữ shimmer.
/// - Kéo quá 85% → thumb hút về cuối, xoay chờ [onConfirm] rồi hiện check.
/// - Thả sớm → thumb bật về (spring).
///
/// Trả về `true` khi đã xác nhận (và [onConfirm] trả `true` nếu có), ngược lại `false`.
class AppSwipeConfirmDialog extends StatefulWidget {
  const AppSwipeConfirmDialog({
    super.key,
    required this.amount,
    this.currency = '₫',
    this.title = 'Xác nhận thanh toán',
    this.details = const [],
    this.swipeText = 'Trượt để xác nhận',
    this.onConfirm,
    this.accentColor = const Color(0xFF2563EB),
    this.playSound = true,
    this.haptics = true,
  });

  final num amount;
  final String currency;
  final String title;

  /// Các dòng (nhãn, giá trị).
  final List<(String, String)> details;
  final String swipeText;

  /// Xử lý sau khi trượt xong — thumb xoay trong lúc chờ. `false`/exception → bật về.
  final Future<bool> Function()? onConfirm;
  final Color accentColor;
  final bool playSound;
  final bool haptics;

  @override
  State<AppSwipeConfirmDialog> createState() => _AppSwipeConfirmDialogState();
}

enum _SwipeState { idle, processing, done }

class _AppSwipeConfirmDialogState extends State<AppSwipeConfirmDialog>
    with SingleTickerProviderStateMixin {
  static const _thumb = 52.0;
  static const _trackPad = 4.0;
  static const _threshold = 0.85;

  /// Thumb position 0..1 — animated for snap / spring back.
  late final AnimationController _pos = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  _SwipeState _state = _SwipeState.idle;
  bool _hitThreshold = false;

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  void _onDrag(DragUpdateDetails d, double travel) {
    if (_state != _SwipeState.idle) return;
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
    if (_state != _SwipeState.idle) return;
    final flung = d.velocity.pixelsPerSecond.dx > 1200 && _pos.value > 0.5;
    if (_pos.value < _threshold && !flung) {
      _pos.animateTo(0, curve: Curves.easeOutBack);
      return;
    }
    _complete();
  }

  Future<void> _complete() async {
    if (_state != _SwipeState.idle) return;
    await _pos.animateTo(1, curve: Curves.easeOutCubic);
    DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
    setState(() => _state = _SwipeState.processing);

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
      setState(() => _state = _SwipeState.idle);
      _hitThreshold = false;
      _pos.animateTo(0, curve: Curves.easeOutBack);
      return;
    }
    setState(() => _state = _SwipeState.done);
    DialogFeedback.play(DialogSound.success, enabled: widget.playSound);
    await Future.delayed(const Duration(milliseconds: 650));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final accent = _state == _SwipeState.done
        ? const Color(0xFF16A34A)
        : widget.accentColor;

    return DialogSurface(
      onClose: _state == _SwipeState.idle
          ? () => Navigator.of(context).pop(false)
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: TextStyle(fontSize: 15, color: muted)),
          const SizedBox(height: 8),
          Text(
            '${formatDialogAmount(widget.amount)} ${widget.currency}',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 20),
          for (final (label, value) in widget.details)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Text(label, style: TextStyle(fontSize: 13, color: muted)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, c) {
              final travel = c.maxWidth - _thumb - _trackPad * 2;
              return AnimatedBuilder(
                animation: _pos,
                builder: (context, _) => _buildTrack(accent, travel),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTrack(Color accent, double travel) {
    final p = _pos.value;
    final x = _trackPad + travel * p;
    return Semantics(
      label: widget.swipeText,
      button: true,
      onTap: _state == _SwipeState.idle
          // Accessibility: screen readers can't swipe — double-tap confirms.
          ? _complete
          : null,
      child: Container(
        height: _thumb + _trackPad * 2,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            // Fill grows behind the thumb.
            Positioned(
              left: _trackPad,
              top: _trackPad,
              bottom: _trackPad,
              width: x - _trackPad + _thumb,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accent.withValues(alpha: 0.25),
                      accent.withValues(alpha: 0.55)
                    ],
                  ),
                  borderRadius: BorderRadius.circular(40),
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
                      widget.swipeText,
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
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
                      _SwipeState.idle => const Icon(
                          Icons.arrow_forward_rounded,
                          key: ValueKey('arrow'),
                          color: Colors.white,
                        ),
                      _SwipeState.processing => const SizedBox.square(
                          key: ValueKey('spin'),
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        ),
                      _SwipeState.done => const Icon(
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
