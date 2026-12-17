import 'package:flutter/material.dart';

/// Bàn phím số tuỳ biến (1–9, phím phụ trái, 0, xoá) — phím thu nhỏ khi nhấn,
/// giữ phím xoá để xoá hết. Dùng cho nhập tiền, PIN...
class AppNumberKeypad extends StatelessWidget {
  const AppNumberKeypad({
    super.key,
    required this.onKey,
    required this.onBackspace,
    this.onClear,
    this.extraKey = '000',
    this.keyHeight = 54,
    this.textColor,
  });

  /// Called with the pressed key label ("0"…"9" or [extraKey]).
  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;

  /// Long-press on backspace.
  final VoidCallback? onClear;

  /// Bottom-left key, e.g. `000` for amounts, `.` for decimals; null → empty slot.
  final String? extraKey;
  final double keyHeight;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final color = textColor ?? Theme.of(context).colorScheme.onSurface;
    Widget key(String label, {VoidCallback? onTap, VoidCallback? onLong, Widget? child}) =>
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: _KeypadKey(
              height: keyHeight,
              onTap: onTap ?? () => onKey(label),
              onLongPress: onLong,
              semanticLabel: label.isEmpty ? 'Xoá' : label,
              child: child ??
                  Text(
                    label,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: color),
                  ),
            ),
          ),
        );

    return Column(
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(children: [for (final k in row) key(k)]),
        Row(
          children: [
            if (extraKey != null) key(extraKey!) else const Expanded(child: SizedBox()),
            key('0'),
            key(
              '',
              onTap: onBackspace,
              onLong: onClear,
              child: Icon(Icons.backspace_outlined, color: color),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeypadKey extends StatefulWidget {
  const _KeypadKey({
    required this.onTap,
    required this.child,
    required this.semanticLabel,
    required this.height,
    this.onLongPress,
  });

  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget child;
  final String semanticLabel;
  final double height;

  @override
  State<_KeypadKey> createState() => _KeypadKeyState();
}

class _KeypadKeyState extends State<_KeypadKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true, // the child Text would otherwise be read twice
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: const Duration(milliseconds: 90),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            height: widget.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _down
                  ? (dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
                  : (dark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
