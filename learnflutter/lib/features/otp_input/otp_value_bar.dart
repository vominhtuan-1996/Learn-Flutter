import 'package:flutter/material.dart';

/// Sits on top of the keyboard and shows what has been typed so far, as in `1 2 3 _ _ _`.
class OtpValueBar extends StatelessWidget {
  const OtpValueBar({
    super.key,
    required this.value,
    required this.length,
    required this.accent,
    this.obscure = false,
    this.onDone,
  });

  final String value;
  final int length;
  final Color accent;

  /// Shows dots only.
  final bool obscure;

  /// Closes the keyboard. Null hides the button.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHigh,
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  label: 'Đã nhập ${value.length} trên $length ký tự',
                  excludeSemantics: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        for (var i = 0; i < length; i++)
                          SizedBox(
                            width: 22,
                            child: AnimatedSwitcher(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 180),
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(scale: animation, child: child),
                              child: Text(
                                i >= value.length ? '_' : (obscure ? '•' : value[i]),
                                key: ValueKey(i < value.length ? value[i] : null),
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: i < value.length ? accent : colors.outline,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        Text('${value.length}/$length'),
                      ],
                    ),
                  ),
                ),
              ),
              if (onDone != null) TextButton(onPressed: onDone, child: const Text('Xong')),
            ],
          ),
        ),
      ),
    );
  }
}
