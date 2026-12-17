import 'package:flutter/services.dart';
import 'package:learnflutter/core/utils/input_formatter/number_input_formatter.dart';

/// Formats a date as `dd/MM/yyyy` while typing and refuses digits that cannot lead to a real one.
///
/// Single digits are completed when nothing else fits or a separator follows: `4` becomes `04`,
/// and `1/2/` becomes `01/02`.
class DateTextFormatter extends TextInputFormatter {
  const DateTextFormatter();

  static const _mask = DigitMaskFormatter('##/##/####');
  static final _notDigit = RegExp(r'\D');
  static final _loose = RegExp(r'^\s*(\d{1,2})\D(\d{1,2})\D(\d{4})\s*$');

  /// Null unless [text] is a complete, real date.
  static DateTime? parse(String text) {
    final digits = text.replaceAll(_notDigit, '');
    if (digits.length != 8 || !_canBeDate(digits)) return null;
    return DateTime(_at(digits, 4, 8), _at(digits, 2, 4), _at(digits, 0, 2));
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final result = _mask.formatEditUpdate(oldValue, _complete(oldValue, newValue));
    final isErasing = newValue.text.length < oldValue.text.length;
    if (isErasing || _isPlausible(result.text)) return result;
    // Erasing in the middle can leave an impossible date. Do not lock the field then.
    return _isPlausible(oldValue.text) ? oldValue : result;
  }

  static bool _isPlausible(String text) => _canBeDate(text.replaceAll(_notDigit, ''));

  /// Adds the leading zeros the user left out.
  static TextEditingValue _complete(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.length < oldValue.text.length) return newValue;

    final pasted = _loose.firstMatch(newValue.text);
    if (pasted != null) {
      return _withCursorAtEnd(
        pasted.group(1)!.padLeft(2, '0') + pasted.group(2)!.padLeft(2, '0') + pasted.group(3)!,
      );
    }

    final text = newValue.text;
    final isTypingAtEnd = text.length == oldValue.text.length + 1 &&
        text.startsWith(oldValue.text) &&
        newValue.selection.end == text.length;
    if (!isTypingAtEnd) return newValue;

    final digits = text.replaceAll(_notDigit, '');
    final last = digits.isEmpty ? 0 : int.parse(digits[digits.length - 1]);
    final endsWithSeparator = text[text.length - 1].contains(_notDigit);
    final completesDay = digits.length == 1 && (endsWithSeparator || last > 3);
    final completesMonth = digits.length == 3 && (endsWithSeparator || last > 1);
    if (!completesDay && !completesMonth) return newValue;
    return _withCursorAtEnd('${digits.substring(0, digits.length - 1)}0$last');
  }

  static TextEditingValue _withCursorAtEnd(String text) => TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );

  static int _at(String digits, int start, int end) => int.parse(digits.substring(start, end));

  /// Whether [digits], the start of ddMMyyyy, can still become a real date.
  static bool _canBeDate(String digits) {
    final length = digits.length;
    if (length >= 1 && _at(digits, 0, 1) > 3) return false;
    if (length >= 2 && (_at(digits, 0, 2) < 1 || _at(digits, 0, 2) > 31)) return false;
    if (length >= 3 && _at(digits, 2, 3) > 1) return false;
    if (length >= 4) {
      final month = _at(digits, 2, 4);
      if (month < 1 || month > 12) return false;
      // Until the year is known, assume a leap year so 29/02 can be typed.
      final year = length == 8 ? _at(digits, 4, 8) : 2000;
      if (_at(digits, 0, 2) > DateTime(year, month + 1, 0).day) return false;
    }
    if (length >= 5 && digits[4] != '1' && digits[4] != '2') return false;
    return true;
  }
}
