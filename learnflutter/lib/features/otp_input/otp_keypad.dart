import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Digits and an erase key, in the usual order or [isShuffled] so that nobody can tell the code
/// from where the finger goes. The order stays as long as the widget does.
class OtpKeypad extends StatefulWidget {
  const OtpKeypad({super.key, required this.onPressed, this.isShuffled = false});

  static const erase = 'erase';

  /// Gets a digit or [erase]. Null turns the keys off.
  final ValueChanged<String>? onPressed;
  final bool isShuffled;

  @override
  State<OtpKeypad> createState() => _OtpKeypadState();
}

class _OtpKeypadState extends State<OtpKeypad> {
  late final List<String> _digits;

  @override
  void initState() {
    super.initState();
    _digits = [for (var i = 1; i <= 10; i++) '${i % 10}'];
    if (widget.isShuffled) _digits.shuffle(math.Random.secure());
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    Widget key(String value) => Expanded(
          child: SizedBox(
            height: 52,
            child: value == OtpKeypad.erase
                ? IconButton(
                    tooltip: 'Xoá',
                    onPressed: onPressed == null ? null : () => onPressed(value),
                    icon: const Icon(Icons.backspace_outlined),
                  )
                : TextButton(
                    onPressed: onPressed == null ? null : () => onPressed(value),
                    child: Text(value, style: const TextStyle(fontSize: 22)),
                  ),
          ),
        );
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < 3; row++)
            Row(children: [for (final digit in _digits.sublist(row * 3, row * 3 + 3)) key(digit)]),
          Row(children: [const Spacer(), key(_digits.last), key(OtpKeypad.erase)]),
        ],
      ),
    );
  }
}
