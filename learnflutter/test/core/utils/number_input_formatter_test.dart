import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/utils/input_formatter/input_date_formatter.dart';
import 'package:learnflutter/core/utils/input_formatter/input_numerical_range_formatter.dart';
import 'package:learnflutter/core/utils/input_formatter/number_input_formatter.dart';
import 'package:learnflutter/core/utils/vn_format.dart';

/// Reads `12|34` as the text 1234 with the cursor after the 2.
TextEditingValue at(String marked) => TextEditingValue(
      text: marked.replaceFirst('|', ''),
      selection: TextSelection.collapsed(offset: marked.indexOf('|')),
    );

String mark(TextEditingValue value) =>
    value.text.replaceRange(value.selection.end, value.selection.end, '|');

/// Types [keys] one by one like a keyboard would. `<` is backspace.
String type(TextInputFormatter formatter, String keys, {String from = '|'}) {
  var value = at(from);
  for (final key in keys.split('')) {
    final cursor = value.selection.end;
    if (key == '<' && cursor == 0) continue;
    final next = key == '<'
        ? TextEditingValue(
            text: value.text.replaceRange(cursor - 1, cursor, ''),
            selection: TextSelection.collapsed(offset: cursor - 1),
          )
        : TextEditingValue(
            text: value.text.replaceRange(cursor, cursor, key),
            selection: TextSelection.collapsed(offset: cursor + 1),
          );
    value = formatter.formatEditUpdate(value, next);
  }
  return mark(value);
}

void main() {
  group('GroupedNumberFormatter', () {
    const whole = GroupedNumberFormatter();
    const decimal = GroupedNumberFormatter(decimalDigits: 2, allowNegative: true);

    test('groups digits as they are typed', () {
      expect(type(whole, '1234567'), '1.234.567|');
      expect(type(whole, '12a3-,4'), '1.234|');
      expect(type(decimal, '-1234,567'), '-1.234,56|');
    });

    test('keeps the cursor by the same digit when editing in the middle', () {
      expect(type(whole, '9', from: '1.2|34'), '12.9|34');
      expect(type(whole, '<', from: '1.23|4.567'), '12|4.567');
    });

    test('backspace on a separator removes the digit before it', () {
      expect(type(whole, '<', from: '1.|234'), '|234');
      expect(type(whole, '<', from: '12.345.|678'), '1.234|.678');
    });

    test('accepts a dot as the decimal key', () {
      expect(type(decimal, '12.5'), '12,5|');
      expect(type(decimal, '1234.5'), '1.234,5|');
    });

    test('handles leading zeros and a leading comma', () {
      expect(type(whole, '007'), '7|');
      expect(type(whole, '0'), '0|');
      expect(type(decimal, ',5'), '0,5|');
      expect(type(decimal, '0,05'), '0,05|');
    });

    test('refuses values beyond the limits', () {
      expect(type(const GroupedNumberFormatter(decimalDigits: 1, max: 100), '1005'), '100|');
      expect(type(whole, '12345678901234'), '1.234.567.890.123|');
    });

    test('erasing everything leaves an empty field', () {
      expect(type(decimal, '<<<<<<', from: '-1.234|'), '|');
    });

    test('parses what it writes', () {
      expect(GroupedNumberFormatter.parse('-1.234.567,89'), -1234567.89);
      expect(GroupedNumberFormatter.parse('12,'), 12);
      expect(GroupedNumberFormatter.parse('-'), isNull);
      expect(GroupedNumberFormatter.parse(''), isNull);
    });

    test('accepts a pasted number without a cursor', () {
      final pasted = whole.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '1 250 000 đ'),
      );
      expect(mark(pasted), '1.250.000|');
    });
  });

  group('DigitMaskFormatter', () {
    const phone = DigitMaskFormatter('#### ### ###');

    test('adds the fillers and ignores extra digits', () {
      expect(type(phone, '0901234567'), '0901 234 567|');
      expect(type(phone, '090123456789'), '0901 234 567|');
    });

    test('edits in the middle and erases across fillers', () {
      expect(type(phone, '<', from: '0901 |234'), '090|2 34');
      expect(type(phone, '<<<<<', from: '0901 2|'), '|');
    });
  });

  group('DateTextFormatter', () {
    const date = DateTextFormatter();
    String paste(String text) =>
        date.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text)).text;

    test('adds the slashes at every length', () {
      expect(type(date, '12'), '12|');
      expect(type(date, '121'), '12/1|'); // Used to throw a RangeError.
      expect(type(date, '31122026'), '31/12/2026|');
      expect(type(date, '3112202699'), '31/12/2026|');
    });

    test('completes single digits', () {
      expect(type(date, '4'), '04|');
      expect(type(date, '452026'), '04/05/2026|');
      expect(type(date, '1/2/2026'), '01/02/2026|');
      expect(type(date, '12/11/2026'), '12/11/2026|');
    });

    test('refuses days and months that do not exist', () {
      expect(type(date, '32'), '3|');
      expect(type(date, '00'), '0|');
      expect(type(date, '1213'), '12/1|');
      expect(type(date, '3104'), '31/0|');
      expect(type(date, '3002'), '30/0|');
      expect(type(date, '12123'), '12/12|');
    });

    test('knows leap years', () {
      expect(type(date, '29022024'), '29/02/2024|');
      expect(type(date, '29022025'), '29/02/202|');
      expect(type(date, '29022100'), '29/02/210|');
    });

    test('can always be erased, also from the middle', () {
      expect(type(date, '<<<<<<<<<<', from: '31/12/2026|'), '|');
      // 3|1/12/2026 without the 3 leaves 11/22/026: impossible, but still editable.
      final shifted = type(date, '<', from: '3|1/12/2026');
      expect(shifted, '|11/22/026');
      expect(type(date, '2', from: shifted), '2|1/12/2026');
    });

    test('accepts pasted dates and rejects nonsense', () {
      expect(paste('1-2-2026'), '01/02/2026');
      expect(paste(' 31.12.2026 '), '31/12/2026');
      expect(paste('31/02/2026'), '');
      expect(paste('abc'), '');
    });

    test('parses only complete, real dates', () {
      expect(DateTextFormatter.parse('29/02/2024'), DateTime(2024, 2, 29));
      expect(DateTextFormatter.parse('29/02/2025'), isNull);
      expect(DateTextFormatter.parse('12/1'), isNull);
    });

    test('no sequence of keys can crash it', () {
      final random = math.Random(1);
      for (var run = 0; run < 500; run++) {
        final keys = [for (var i = 0; i < 25; i++) '0123456789/<-a'[random.nextInt(14)]].join();
        expect(type(date, keys).length, lessThanOrEqualTo(11), reason: keys);
      }
    });
  });

  group('NumericalRangeFormatter', () {
    final range = NumericalRangeFormatter(min: 5, max: 100);

    test('keeps the previous text instead of throwing on a broken number', () {
      expect(mark(range.formatEditUpdate(at('1.2|'), at('1.2.|3'))), '1.2|');
      final whole = NumericalIntegerRangeFormatter(min: 1, max: 9);
      expect(mark(whole.formatEditUpdate(at('1|'), at('1.|'))), '1|');
    });

    test('puts the cursor at the end when it corrects to the minimum', () {
      expect(mark(range.formatEditUpdate(at('|'), at('1|'))), '5.0|');
    });
  });

  test('reads negative amounts', () {
    expect(readVndAmount(-1250000), 'Âm một triệu hai trăm năm mươi nghìn đồng');
  });
}
