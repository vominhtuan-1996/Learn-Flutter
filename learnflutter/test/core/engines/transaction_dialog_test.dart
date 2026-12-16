import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    void Function(BuildContext context) show, {
    bool settle = true,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => show(context),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // Pending loops forever — pump past the entrance instead of settling.
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
    }
  }

  testWidgets('success shows formatted amount, details and transaction id',
      (tester) async {
    await open(
      tester,
      (c) => AppDialogEngine.showTransactionSuccess(
        c,
        amount: 1250000,
        details: const [('Người nhận', 'NGUYEN VAN A')],
        transactionId: 'FT123',
        enableTilt: false,
      ),
    );

    expect(find.text('Giao dịch thành công'), findsOneWidget);
    expect(find.text('1.250.000 ₫'), findsOneWidget);
    expect(find.text('NGUYEN VAN A'), findsOneWidget);
    expect(find.text('FT123'), findsOneWidget);
  });

  testWidgets('success done button closes dialog and calls onDone',
      (tester) async {
    var done = false;
    await open(
      tester,
      (c) => AppDialogEngine.showTransactionSuccess(
        c,
        amount: 1000,
        enableTilt: false,
        onDone: () => done = true,
      ),
    );

    await tester.tap(find.text('Hoàn tất'));
    await tester.pumpAndSettle();

    expect(done, isTrue);
    expect(find.text('Giao dịch thành công'), findsNothing);
  });

  testWidgets('failed shows reason and retry closes dialog then calls onRetry',
      (tester) async {
    var retried = false;
    await open(
      tester,
      (c) => AppDialogEngine.showTransactionFailed(
        c,
        amount: 50000,
        reason: 'Số dư không đủ',
        enableTilt: false,
        onRetry: () => retried = true,
      ),
    );

    expect(find.text('Giao dịch thất bại'), findsOneWidget);
    expect(find.text('Số dư không đủ'), findsOneWidget);
    expect(find.text('Đóng'), findsOneWidget);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(retried, isTrue);
    expect(find.text('Giao dịch thất bại'), findsNothing);
  });

  testWidgets('failed without onRetry hides retry button', (tester) async {
    await open(
      tester,
      (c) => AppDialogEngine.showTransactionFailed(
        c,
        amount: 50000,
        enableTilt: false,
      ),
    );

    expect(find.text('Thử lại'), findsNothing);
    expect(find.text('Đóng'), findsOneWidget);
  });

  testWidgets('pending shows default message and closes on acknowledge',
      (tester) async {
    await open(
      tester,
      (c) => AppDialogEngine.showTransactionPending(
        c,
        amount: 5000000,
        enableTilt: false,
      ),
      settle: false,
    );

    expect(find.text('Giao dịch đang xử lý'), findsOneWidget);
    expect(find.text('5.000.000 ₫'), findsOneWidget);
    expect(find.textContaining('ngân hàng xử lý'), findsOneWidget);

    await tester.tap(find.text('Đã hiểu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Giao dịch đang xử lý'), findsNothing);
  });

  group('pending result morph', () {
    Future<void> pendingWith(
      WidgetTester tester,
      Future<AppTransactionResult> result, {
      VoidCallback? onRetry,
    }) =>
        open(
          tester,
          (c) => AppDialogEngine.showTransactionPending(
            c,
            amount: 100000,
            enableTilt: false,
            onRetry: onRetry,
            result: result,
          ),
          settle: false,
        );

    testWidgets('instant result still shows pending for the minimum time',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => AppDialogEngine.showTransactionPending(
              context,
              amount: 100000,
              enableTilt: false,
              result: Future.value(const AppTransactionResult.success()),
            ),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('Giao dịch đang xử lý'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 700)); // past 1.6s
      await tester.pumpAndSettle();
      expect(find.text('Giao dịch thành công'), findsOneWidget);
    });

    testWidgets('morphs to success, hides pending message, shows Hoàn tất',
        (tester) async {
      final c = Completer<AppTransactionResult>();
      await pendingWith(tester, c.future);
      expect(find.text('Giao dịch đang xử lý'), findsOneWidget);

      c.complete(const AppTransactionResult.success());
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Giao dịch thành công'), findsOneWidget);
      expect(find.textContaining('ngân hàng xử lý'), findsNothing);
      expect(find.text('Hoàn tất'), findsOneWidget);
    });

    testWidgets('morphs to failed with reason and retry button',
        (tester) async {
      final c = Completer<AppTransactionResult>();
      var retried = false;
      await pendingWith(tester, c.future, onRetry: () => retried = true);

      c.complete(const AppTransactionResult.failed(message: 'Bị từ chối'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Giao dịch thất bại'), findsOneWidget);
      expect(find.text('Bị từ chối'), findsOneWidget);
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(retried, isTrue);
    });

    testWidgets('error keeps pending and asks to check history, never failed',
        (tester) async {
      final c = Completer<AppTransactionResult>();
      await pendingWith(tester, c.future);

      c.completeError(Exception('timeout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Giao dịch đang xử lý'), findsOneWidget);
      expect(find.text('Giao dịch thất bại'), findsNothing);
      expect(find.textContaining('kiểm tra lịch sử'), findsOneWidget);
    });
  });
}
