import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/number_formart/number_format_screen.dart';

void main() {
  /// Some locales separate with non-breaking spaces.
  String plain(String text) => text.replaceAll(RegExp(r'[  ]'), ' ');

  test('each region writes the same number its own way', () {
    expect(plain(NumberRegion.vietnam.currency(1234567.891)), '1.234.568 ₫');
    expect(NumberRegion.unitedStates.currency(1234567.891), r'$1,234,567.89');
    expect(plain(NumberRegion.germany.currency(1234567.891)), '1.234.567,89 €');
    expect(NumberRegion.india.currency(1234567.891), '₹12,34,567.89');
    expect(NumberRegion.japan.currency(1234567.891), '¥1,234,568');
    expect(NumberRegion.vietnam.decimal(2.5, 3), '2,500');
    expect(plain(NumberRegion.vietnam.percent(12.5, 1)), '12,5%');
    expect(plain(NumberRegion.vietnam.compact(1250000)), '1,25 triệu');
    expect(NumberRegion.vietnam.scientific(1234567, 2), '1,23 × 10⁶');
    expect(NumberRegion.unitedStates.scientific(-0.00012, 1), '-1.2 × 10⁻⁴');
  });

  testWidgets('typing updates every result and copying works', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: NumberFormatterScreen()));

    final input = find.byType(TextField).first;
    await tester.enterText(input, '-2500000');
    await tester.pump();
    expect(find.text('-2.500.000'), findsOneWidget);
    expect(find.text('Âm hai triệu năm trăm nghìn đồng'), findsOneWidget);

    await tester.tap(find.text('Mỹ'));
    await tester.pump();
    await tester.tap(find.text('Tiền tệ'));
    await tester.pump();
    expect(copied, r'-$2,500,000.00');

    await tester.enterText(input, '');
    await tester.pump();
    expect(find.text('Nhập số để xem các cách hiển thị'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
