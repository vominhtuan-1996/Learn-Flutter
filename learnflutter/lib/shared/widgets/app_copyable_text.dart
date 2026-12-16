import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Chữ **chạm để sao chép**: icon copy chuyển thành dấu tick trong chốc lát, rung nhẹ,
/// tuỳ chọn hiện SnackBar. Dùng cho mã giao dịch, số tài khoản, mã giới thiệu...
class AppCopyableText extends StatefulWidget {
  const AppCopyableText(
    this.text, {
    super.key,
    this.copyValue,
    this.style,
    this.iconColor,
    this.iconSize = 16,
    this.snackBarMessage = 'Đã sao chép',
    this.onCopied,
  });

  final String text;

  /// What goes to the clipboard — defaults to [text] (e.g. strip spaces here).
  final String? copyValue;
  final TextStyle? style;
  final Color? iconColor;
  final double iconSize;

  /// Null → no SnackBar.
  final String? snackBarMessage;
  final VoidCallback? onCopied;

  @override
  State<AppCopyableText> createState() => _AppCopyableTextState();
}

class _AppCopyableTextState extends State<AppCopyableText> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(
        ClipboardData(text: widget.copyValue ?? widget.text));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _copied = false);
    });
    final msg = widget.snackBarMessage;
    if (msg != null) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
            SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
    }
    widget.onCopied?.call();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.iconColor ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: _copied ? 'Đã sao chép ${widget.text}' : 'Sao chép ${widget.text}',
      excludeSemantics: true,
      child: InkWell(
        onTap: _copy,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(widget.text, style: widget.style)),
              const SizedBox(width: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (c, a) => ScaleTransition(
                  scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
                  child: FadeTransition(opacity: a, child: c),
                ),
                child: Icon(
                  _copied ? Icons.check_circle_rounded : Icons.copy_rounded,
                  key: ValueKey(_copied),
                  size: widget.iconSize,
                  color: _copied ? const Color(0xFF16A34A) : color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
