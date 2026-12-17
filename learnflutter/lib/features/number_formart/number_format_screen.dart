import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:learnflutter/core/utils/input_formatter/input_date_formatter.dart';
import 'package:learnflutter/core/utils/input_formatter/number_input_formatter.dart';
import 'package:learnflutter/core/utils/vn_format.dart';

/// One way of writing numbers: where the separators go and which currency is usual.
enum NumberRegion {
  vietnam('Việt Nam', 'vi', '₫', 0),
  unitedStates('Mỹ', 'en_US', r'$', 2),
  germany('Đức', 'de', '€', 2),
  india('Ấn Độ', 'en_IN', '₹', 2),
  japan('Nhật', 'ja', '¥', 0);

  const NumberRegion(this.label, this.locale, this.symbol, this.currencyDigits);

  final String label;
  final String locale;
  final String symbol;
  final int currencyDigits;

  String decimal(num value, int digits) =>
      NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: digits).format(value);

  String currency(num value) =>
      NumberFormat.currency(locale: locale, symbol: symbol, decimalDigits: currencyDigits)
          .format(value);

  String compact(num value) => NumberFormat.compactLong(locale: locale).format(value);

  /// [value] is already a percentage: 12.5 gives 12.5%.
  String percent(num value, int digits) =>
      NumberFormat.decimalPercentPattern(locale: locale, decimalDigits: digits).format(value / 100);

  /// intl's own pattern rounds the mantissa to a whole number, so it is built by hand.
  String scientific(num value, int digits) {
    final [mantissa, exponent] = value.toStringAsExponential(digits).split('e');
    final power = exponent.replaceFirst('+', '').split('').map((char) => _superscript[char]).join();
    return '${decimal(double.parse(mantissa), digits)} × 10$power';
  }

  static const _superscript = {
    '-': '⁻',
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
  };
}

class NumberFormatterScreen extends StatefulWidget {
  const NumberFormatterScreen({super.key});

  @override
  State<NumberFormatterScreen> createState() => _NumberFormatterScreenState();
}

class _NumberFormatterScreenState extends State<NumberFormatterScreen> {
  static const int _inputDecimals = 4;

  final _input = TextEditingController(text: '1.234.567,891');
  var _region = NumberRegion.vietnam;
  int _digits = 2;

  @override
  void initState() {
    super.initState();
    _input.addListener(_onChanged);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Đã chép $text'), duration: const Duration(seconds: 1)),
      );
  }

  List<(IconData, String, String)> _results(double value) => [
        (Icons.payments_rounded, 'Tiền tệ', _region.currency(value)),
        (Icons.tag_rounded, 'Số thập phân', _region.decimal(value, _digits)),
        (Icons.compress_rounded, 'Rút gọn', _region.compact(value)),
        (Icons.percent_rounded, 'Phần trăm', _region.percent(value, _digits)),
        (Icons.science_rounded, 'Khoa học', _region.scientific(value, _digits)),
        (Icons.record_voice_over_rounded, 'Đọc bằng chữ', readVndAmount(value.round())),
      ];

  @override
  Widget build(BuildContext context) {
    final value = GroupedNumberFormatter.parse(_input.text);
    return Scaffold(
      appBar: AppBar(title: const Text('Number Format')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            _NumberField(
              controller: _input,
              label: 'Nhập một số',
              style: Theme.of(context).textTheme.headlineSmall,
              formatter:
                  const GroupedNumberFormatter(decimalDigits: _inputDecimals, allowNegative: true),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final region in NumberRegion.values)
                  ChoiceChip(
                    label: Text(region.label),
                    selected: region == _region,
                    onSelected: (_) => setState(() => _region = region),
                  ),
              ],
            ),
            Row(
              children: [
                const Text('Số lẻ'),
                Expanded(
                  child: Slider(
                    value: _digits.toDouble(),
                    max: _inputDecimals.toDouble(),
                    divisions: _inputDecimals,
                    label: '$_digits',
                    onChanged: (digits) => setState(() => _digits = digits.round()),
                  ),
                ),
                Text('$_digits'),
              ],
            ),
            if (value == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text('Nhập số để xem các cách hiển thị')),
              )
            else
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (icon, label, text) in _results(value))
                      ListTile(
                        leading: Icon(icon),
                        title: Text(label, style: Theme.of(context).textTheme.bodySmall),
                        subtitle: Text(
                          text,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        trailing: const Icon(Icons.copy_rounded, size: 18),
                        onTap: () => _copy(text),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            Text(
              'Định dạng khi gõ',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const _NumberField(
              label: 'Số tiền',
              hint: '1.250.000',
              suffix: '₫',
              formatter: GroupedNumberFormatter(),
            ),
            const _NumberField(
              label: 'Phần trăm (tối đa 100)',
              hint: '12,5',
              suffix: '%',
              formatter: GroupedNumberFormatter(decimalDigits: 2, max: 100),
            ),
            const _NumberField(
              label: 'Nhiệt độ (có số âm)',
              hint: '-12,5',
              suffix: '°C',
              formatter: GroupedNumberFormatter(decimalDigits: 1, allowNegative: true, max: 273),
            ),
            const _NumberField(
              label: 'Ngày',
              hint: '31/12/2026',
              formatter: DateTextFormatter(),
            ),
            const _NumberField(
              label: 'Số điện thoại',
              hint: '0901 234 567',
              formatter: DigitMaskFormatter('#### ### ###'),
            ),
            const _NumberField(
              label: 'Số thẻ',
              hint: '4111 1111 1111 1111',
              formatter: DigitMaskFormatter('#### #### #### ####'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.formatter,
    this.controller,
    this.hint,
    this.suffix,
    this.style,
  });

  final String label;
  final TextInputFormatter formatter;
  final TextEditingController? controller;
  final String? hint;
  final String? suffix;
  final TextStyle? style;

  /// The iOS number pads have no minus key, so signed fields need the full keyboard.
  TextInputType get _keyboard => switch (formatter) {
        GroupedNumberFormatter(allowNegative: true) =>
          const TextInputType.numberWithOptions(signed: true, decimal: true),
        // Has a slash key, to finish a day or month of one digit.
        DateTextFormatter() => TextInputType.datetime,
        GroupedNumberFormatter(:final decimalDigits) =>
          TextInputType.numberWithOptions(decimal: decimalDigits > 0),
        _ => TextInputType.number,
      };

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: controller,
          style: style,
          keyboardType: _keyboard,
          inputFormatters: [formatter],
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            suffixText: suffix,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );
}
