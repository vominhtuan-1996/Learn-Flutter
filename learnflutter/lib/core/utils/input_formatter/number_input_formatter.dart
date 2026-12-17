import 'package:flutter/services.dart';

/// Groups digits the Vietnamese way while typing: `1234567,5` becomes `1.234.567,5`.
///
/// The cursor stays next to the digit it was at, also when editing in the middle.
class GroupedNumberFormatter extends TextInputFormatter {
  const GroupedNumberFormatter({
    this.decimalDigits = 0,
    this.allowNegative = false,
    this.maxIntegerDigits = 13,
    this.max,
  });

  static const String _group = '.';
  static const String _decimal = ',';

  final int decimalDigits;
  final bool allowNegative;

  /// 13 digits plus a few decimals still fit a double exactly enough to show.
  final int maxIntegerDigits;

  /// Edits that would go beyond this size, in either direction, are refused.
  final double? max;

  /// Null when [text] holds no number yet, such as `` or `-`.
  static double? parse(String text) =>
      double.tryParse(text.replaceAll(_group, '').replaceAll(_decimal, '.'));

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    var cursor = newValue.selection.isValid ? newValue.selection.end : text.length;

    if (_typedDotAt(cursor, oldValue, newValue)) {
      // Keyboards without a comma key send a dot for the decimal point.
      text = text.replaceRange(cursor - 1, cursor, _decimal);
    } else if (_erasedSeparator(oldValue, newValue) && cursor > 0) {
      // Backspace on a separator takes the digit before it, otherwise nothing would happen.
      text = text.replaceRange(cursor - 1, cursor, '');
      cursor--;
    }

    final number = _clean(text, cursor);
    if (number.integer.length > maxIntegerDigits) return oldValue;
    final value = parse(number.plain);
    if (max != null && value != null && value.abs() > max!) return oldValue;

    final formatted = number.formatted;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: _offsetAfter(formatted, number.before)),
    );
  }

  bool _typedDotAt(int cursor, TextEditingValue oldValue, TextEditingValue newValue) =>
      decimalDigits > 0 &&
      cursor > 0 &&
      newValue.text.length == oldValue.text.length + 1 &&
      newValue.text[cursor - 1] == _group &&
      !oldValue.text.contains(_decimal);

  static bool _erasedSeparator(TextEditingValue oldValue, TextEditingValue newValue) =>
      oldValue.text.length == newValue.text.length + 1 &&
      oldValue.text.replaceAll(_group, '') == newValue.text.replaceAll(_group, '');

  _Number _clean(String text, int cursor) {
    var isNegative = false;
    var hasDecimal = false;
    final integer = StringBuffer();
    final fraction = StringBuffer();
    var before = 0; // Kept characters in front of the cursor.

    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      final isDigit = char.compareTo('0') >= 0 && char.compareTo('9') <= 0;
      var isKept = true;
      if (char == '-' && allowNegative && !isNegative && integer.isEmpty && !hasDecimal) {
        isNegative = true;
      } else if (char == _decimal && decimalDigits > 0 && !hasDecimal) {
        hasDecimal = true;
        if (integer.isEmpty) {
          integer.write('0');
          if (i < cursor) before++;
        }
      } else if (isDigit && !hasDecimal) {
        if (integer.toString() == '0') {
          // "05" becomes "5": the new digit takes the place of the zero.
          integer.clear();
          if (i <= cursor && before > 0) before--;
        }
        integer.write(char);
      } else if (isDigit && fraction.length < decimalDigits) {
        fraction.write(char);
      } else {
        isKept = false;
      }
      if (isKept && i < cursor) before++;
    }
    return _Number(
      isNegative: isNegative,
      integer: integer.toString(),
      fraction: hasDecimal ? '$_decimal$fraction' : '',
      before: before,
    );
  }

  /// Offset in [formatted] right after its first [count] characters that are not separators.
  static int _offsetAfter(String formatted, int count) {
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (seen == count) return i;
      if (formatted[i] != _group) seen++;
    }
    return formatted.length;
  }
}

class _Number {
  const _Number({
    required this.isNegative,
    required this.integer,
    required this.fraction,
    required this.before,
  });

  final bool isNegative;
  final String integer;

  /// Includes the decimal comma, empty when there is none.
  final String fraction;
  final int before;

  String get _sign => isNegative ? '-' : '';

  String get plain => '$_sign$integer$fraction';

  String get formatted {
    final grouped = integer.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
    return '$_sign$grouped$fraction';
  }
}

/// Lays digits over a [mask] where every `#` is one digit: `#### ### ###` for a phone number.
class DigitMaskFormatter extends TextInputFormatter {
  const DigitMaskFormatter(this.mask);

  final String mask;

  static final _notDigit = RegExp(r'\D');

  int get _capacity => '#'.allMatches(mask).length;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final cursor = newValue.selection.isValid ? newValue.selection.end : newValue.text.length;
    var digits = newValue.text.replaceAll(_notDigit, '');
    var before = newValue.text.substring(0, cursor).replaceAll(_notDigit, '').length;

    final isErasing = newValue.text.length < oldValue.text.length;
    if (isErasing && digits == oldValue.text.replaceAll(_notDigit, '') && before > 0) {
      // Only a filler of the mask was erased: take the digit before it.
      digits = digits.replaceRange(before - 1, before, '');
      before--;
    }
    if (digits.length > _capacity) digits = digits.substring(0, _capacity);
    if (before > digits.length) before = digits.length;

    final result = StringBuffer();
    var used = 0;
    var offset = 0;
    for (var i = 0; i < mask.length && used < digits.length; i++) {
      if (mask[i] == '#') {
        result.write(digits[used++]);
        if (used == before) offset = result.length;
      } else {
        result.write(mask[i]);
      }
    }
    return TextEditingValue(
      text: result.toString(),
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
