import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';
import 'package:learnflutter/core/utils/vn_format.dart';
import 'package:learnflutter/shared/widgets/inputs/app_number_keypad.dart';

/// Dialog nhập số tiền bằng bàn phím số riêng:
/// - Số tiền to, nảy nhẹ mỗi lần bấm; đọc bằng chữ tiếng Việt bên dưới.
/// - Chip số tiền nhanh, kiểm tra số dư / hạn mức realtime (vượt → đỏ + rung lắc).
/// - Giữ nút xoá để xoá hết.
///
/// Trả về số tiền đã nhập, hoặc `null` khi huỷ.
class AppAmountInputDialog extends StatefulWidget {
  const AppAmountInputDialog({
    super.key,
    this.title = 'Nhập số tiền',
    this.initialAmount,
    this.balance,
    this.min = 1000,
    this.max,
    this.quickAmounts = const [100000, 500000, 1000000, 2000000],
    this.currency = '₫',
    this.confirmText = 'Tiếp tục',
    this.showInWords = true,
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  });

  final String title;
  final int? initialAmount;

  /// Số dư khả dụng — null → không kiểm tra số dư.
  final num? balance;
  final num min;

  /// Hạn mức tối đa mỗi giao dịch — null → không giới hạn (ngoài [balance]).
  final num? max;
  final List<int> quickAmounts;
  final String currency;
  final String confirmText;

  /// Hiện dòng đọc số tiền bằng chữ.
  final bool showInWords;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppAmountInputDialog> createState() => _AppAmountInputDialogState();
}

class _AppAmountInputDialogState extends State<AppAmountInputDialog> {
  static const _maxDigits = 12; // up to 999 tỷ
  static const _error = Color(0xFFDC2626);

  late String _digits = widget.initialAmount?.toString() ?? '';
  int _bump = 0; // re-keys the amount pop animation
  int _shake = 0; // re-keys the error shake

  int get _amount => int.tryParse(_digits) ?? 0;

  String? get _limitError {
    final a = _amount;
    if (a == 0) return null;
    if (widget.balance != null && a > widget.balance!) {
      return 'Vượt quá số dư khả dụng';
    }
    if (widget.max != null && a > widget.max!) {
      return 'Vượt hạn mức ${formatDialogAmount(widget.max!)} ${widget.currency}/giao dịch';
    }
    return null;
  }

  bool get _valid => _amount >= widget.min && _limitError == null;

  void _set(String digits) {
    final wasError = _limitError != null;
    setState(() {
      _digits = digits.replaceFirst(RegExp(r'^0+'), '');
      _bump++;
    });
    if (!wasError && _limitError != null) {
      // Crossed the limit just now → shake once + heavy tick.
      setState(() => _shake++);
      DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
    } else {
      DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    }
  }

  void _press(String key) {
    final next = _digits + key;
    if (next.replaceFirst(RegExp(r'^0+'), '').length > _maxDigits) return;
    _set(next);
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    _set(_digits.substring(0, _digits.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final error = _limitError;
    final amountColor = error != null ? _error : text;

    Widget amount = Text(
      '${formatDialogAmount(_amount)} ${widget.currency}',
      style: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: _digits.isEmpty ? muted.withValues(alpha: 0.5) : amountColor,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    )
        .animate(key: ValueKey(_bump))
        .scaleXY(begin: 1.06, end: 1, duration: 160.ms, curve: Curves.easeOut);
    if (_shake > 0 && error != null) {
      amount =
          amount.animate(key: ValueKey('s$_shake')).shakeX(hz: 6, amount: 6);
    }

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: TextStyle(fontSize: 15, color: muted)),
          const SizedBox(height: 10),
          FittedBox(fit: BoxFit.scaleDown, child: amount),
          const SizedBox(height: 4),
          SizedBox(
            height: 36,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                error ??
                    (widget.showInWords && _amount > 0
                        ? readVndAmount(_amount)
                        : widget.balance != null
                            ? 'Số dư: ${formatDialogAmount(widget.balance!)} ${widget.currency}'
                            : 'Tối thiểu ${formatDialogAmount(widget.min)} ${widget.currency}'),
                key: ValueKey(error ?? _amount),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontStyle:
                      error == null && _amount > 0 ? FontStyle.italic : null,
                  color: error != null ? _error : muted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final q in widget.quickAmounts)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_short(q)),
                      selected: _amount == q,
                      onSelected: (_) => _set('$q'),
                      selectedColor: widget.accentColor.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _amount == q ? widget.accentColor : text,
                      ),
                      side: BorderSide(
                        color: _amount == q
                            ? widget.accentColor
                            : muted.withValues(alpha: 0.3),
                      ),
                      showCheckmark: false,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppNumberKeypad(
            onKey: _press,
            onBackspace: _backspace,
            onClear: () => _set(''),
            textColor: text,
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _valid ? () => Navigator.of(context).pop(_amount) : null,
            style: FilledButton.styleFrom(
              backgroundColor: widget.accentColor,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              widget.confirmText,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  /// 500000 → "500K", 2000000 → "2Tr".
  static String _short(int v) {
    if (v >= 1000000000) return '${_trim(v / 1000000000)} tỷ';
    if (v >= 1000000) return '${_trim(v / 1000000)}Tr';
    if (v >= 1000) return '${_trim(v / 1000)}K';
    return '$v';
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}
