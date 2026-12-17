import 'package:flutter/material.dart';
import 'package:learnflutter/core/utils/vn_format.dart';

/// Số tiền **lăn từng chữ số** như đồng hồ odometer khi giá trị đổi
/// (định dạng `1.250.000 ₫`). Mỗi cột giữ vị trí tính từ phải nên hàng đơn vị
/// không nhảy khi số chữ số thay đổi.
class AppAnimatedAmount extends StatelessWidget {
  const AppAnimatedAmount({
    super.key,
    required this.value,
    this.currency = '₫',
    this.prefix = '',
    this.style,
    this.duration = const Duration(milliseconds: 700),
    this.curve = Curves.easeOutCubic,
  });

  final num value;

  /// Suffix after the number; empty → none.
  final String currency;

  /// E.g. `+` / `-` for transaction deltas.
  final String prefix;
  final TextStyle? style;
  final Duration duration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    // Merged like Text does: the digits must be measured in the font they are drawn with.
    final textStyle = DefaultTextStyle.of(context).style.merge(style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final formatted = formatAmount(value);
    final reduce = MediaQuery.of(context).disableAnimations;
    final painter = TextPainter(
      text: TextSpan(text: '0', style: textStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final digitHeight = painter.height;
    final digitWidth =
        painter.width; // tabular figures: every digit is this wide
    final chars = formatted.split('');

    return Semantics(
      label: '$prefix$formatted ${currency.isEmpty ? '' : currency}'.trim(),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (prefix.isNotEmpty) Text(prefix, style: textStyle),
          for (var i = 0; i < chars.length; i++)
            if (RegExp(r'\d').hasMatch(chars[i]))
              _DigitColumn(
                // Position from the right keeps units/tens stable when length changes.
                key: ValueKey('d${chars.length - i}'),
                digit: int.parse(chars[i]),
                height: digitHeight,
                width: digitWidth,
                style: textStyle,
                duration: reduce ? Duration.zero : duration,
                curve: curve,
              )
            else
              Text(chars[i],
                  key: ValueKey('s${chars.length - i}'), style: textStyle),
          if (currency.isNotEmpty) Text(' $currency', style: textStyle),
        ],
      ),
    );
  }
}

class _DigitColumn extends StatelessWidget {
  const _DigitColumn({
    super.key,
    required this.digit,
    required this.height,
    required this.width,
    required this.style,
    required this.duration,
    required this.curve,
  });

  final int digit;
  final double height;
  final double width;
  final TextStyle style;
  final Duration duration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: digit.toDouble()),
      duration: duration,
      curve: curve,
      builder: (_, v, __) => SizedBox(
        width: width,
        height: height,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: height * 10,
            maxWidth: width,
            child: Transform.translate(
              offset: Offset(0, -v * height),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var d = 0; d < 10; d++)
                    SizedBox(height: height, child: Text('$d', style: style)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
