import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';

void main() {
  Future<void> open(WidgetTester tester, {VoidCallback? onDone}) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => AppDialogEngine.showTransactionSuccess(
            context,
            amount: 1250000,
            details: const [('Người nhận', 'NGUYEN VAN A')],
            transactionId: 'FT123',
            enableTilt: false,
            onDone: onDone,
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows formatted amount, details and transaction id after animation',
      (tester) async {
    await open(tester);

    expect(find.text('Giao dịch thành công'), findsOneWidget);
    expect(find.text('1.250.000 ₫'), findsOneWidget);
    expect(find.text('NGUYEN VAN A'), findsOneWidget);
    expect(find.text('FT123'), findsOneWidget);
  });

  testWidgets('done button closes dialog and calls onDone', (tester) async {
    var done = false;
    await open(tester, onDone: () => done = true);

    await tester.tap(find.text('Hoàn tất'));
    await tester.pumpAndSettle();

    expect(done, isTrue);
    expect(find.text('Giao dịch thành công'), findsNothing);
  });
}
