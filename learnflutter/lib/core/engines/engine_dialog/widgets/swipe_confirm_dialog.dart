import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';
import 'package:learnflutter/shared/widgets/buttons/app_swipe_button.dart';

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

class _AppSwipeConfirmDialogState extends State<AppSwipeConfirmDialog> {
  AppSwipeState _state = AppSwipeState.idle;

  Future<void> _onCompleted() async {
    // Let the tick + chime register before closing.
    await Future.delayed(const Duration(milliseconds: 650));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);

    return DialogSurface(
      onClose: _state == AppSwipeState.idle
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
          AppSwipeButton(
            label: widget.swipeText,
            onConfirm: widget.onConfirm,
            onCompleted: _onCompleted,
            onStateChanged: (s) => setState(() => _state = s),
            color: widget.accentColor,
            playSound: widget.playSound,
            haptics: widget.haptics,
          ),
        ],
      ),
    );
  }
}
