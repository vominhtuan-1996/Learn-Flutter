import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Giá trị nhạy cảm (số dư, số tài khoản, số thẻ) **che mặc định**:
/// - Nút con mắt → gọi [authenticate] (vd Face ID) trước khi hiện.
/// - Hiện ra kiểu xáo ký tự (chữ số chạy rồi dừng dần từ trái sang phải).
/// - Tự che lại sau [revealFor]. Screen reader không đọc giá trị khi đang che.
class AppMaskedValue extends StatefulWidget {
  const AppMaskedValue({
    super.key,
    required this.value,
    this.masked,
    this.authenticate,
    this.revealFor = const Duration(seconds: 10),
    this.style,
    this.iconColor,
    this.semanticLabel = 'Giá trị',
  });

  final String value;

  /// Text while hidden — default keeps separators and replaces digits/letters with `•`.
  final String? masked;

  /// Gate before revealing; null → reveal immediately.
  final Future<bool> Function()? authenticate;
  final Duration revealFor;
  final TextStyle? style;
  final Color? iconColor;

  /// What the value is, for screen readers ("Số dư", "Số tài khoản"...).
  final String semanticLabel;

  /// `1.250.000 ₫` → `•.•••.••• ₫`.
  static String defaultMask(String v) =>
      v.replaceAll(RegExp(r'[0-9A-Za-z]'), '•');

  @override
  State<AppMaskedValue> createState() => _AppMaskedValueState();
}

class _AppMaskedValueState extends State<AppMaskedValue>
    with SingleTickerProviderStateMixin {
  bool _revealed = false;
  bool _busy = false;
  Timer? _hide;
  final _rnd = math.Random();
  late final AnimationController _scramble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  @override
  void dispose() {
    _hide?.cancel();
    _scramble.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_revealed) {
      _hide?.cancel();
      setState(() => _revealed = false);
      return;
    }
    if (_busy) return;
    if (widget.authenticate != null) {
      setState(() => _busy = true);
      var ok = false;
      try {
        ok = await widget.authenticate!();
      } catch (_) {}
      if (!mounted) return;
      setState(() => _busy = false);
      if (!ok) return;
    }
    HapticFeedback.lightImpact();
    setState(() => _revealed = true);
    if (MediaQuery.of(context).disableAnimations) {
      _scramble.value = 1;
    } else {
      _scramble.forward(from: 0);
    }
    _hide?.cancel();
    _hide = Timer(widget.revealFor, () {
      if (mounted) setState(() => _revealed = false);
    });
  }

  String get _shown {
    if (!_revealed) {
      return widget.masked ?? AppMaskedValue.defaultMask(widget.value);
    }
    final v = widget.value;
    final settled = (_scramble.value * v.length).floor();
    return String.fromCharCodes([
      for (var i = 0; i < v.length; i++)
        // Only digits flicker; separators and symbols stay put.
        i < settled || !RegExp(r'\d').hasMatch(v[i])
            ? v.codeUnitAt(i)
            : 48 + _rnd.nextInt(10),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.iconColor ?? Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Semantics(
            label: _revealed
                ? '${widget.semanticLabel}: ${widget.value}'
                : '${widget.semanticLabel} đang được ẩn',
            excludeSemantics: true,
            child: AnimatedBuilder(
              animation: _scramble,
              builder: (_, __) => Text(
                _shown,
                style: (widget.style ?? DefaultTextStyle.of(context).style)
                    .copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox.square(
          dimension: 32,
          child: _busy
              ? Padding(
                  padding: const EdgeInsets.all(8),
                  child:
                      CircularProgressIndicator(strokeWidth: 2, color: color),
                )
              : IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 20,
                  tooltip: _revealed ? 'Ẩn' : 'Hiện',
                  onPressed: _toggle,
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      _revealed
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      key: ValueKey(_revealed),
                      color: color,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
