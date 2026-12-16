import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';

/// Pumps an app with a button that runs [show] and stores its result.
/// Dialogs here loop animations (shimmer, idle wiggle) → never pumpAndSettle.
Future<List<Object?>> _open(
  WidgetTester tester,
  Future<Object?> Function(BuildContext context) show,
) async {
  final results = <Object?>[];
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () async => results.add(await show(context)),
        child: const Text('open'),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return results;
}

Future<void> _wait(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  group('transaction dialog options', () {
    testWidgets('autoCloseAfter closes the dialog and calls onDone',
        (tester) async {
      var done = false;
      await _open(
        tester,
        (c) => AppDialogEngine.showTransactionSuccess(
          c,
          amount: 1000,
          enableTilt: false,
          playSound: false,
          autoCloseAfter: const Duration(seconds: 1),
          onDone: () => done = true,
        ),
      );
      expect(find.text('Giao dịch thành công'), findsOneWidget);

      await _wait(tester, 1600 + 1100); // entrance + countdown
      await tester.pumpAndSettle();

      expect(done, isTrue);
      expect(find.text('Giao dịch thành công'), findsNothing);
    });

    testWidgets('swipe down past threshold dismisses, short swipe springs back',
        (tester) async {
      await _open(
        tester,
        (c) => AppDialogEngine.showTransactionFailed(
          c,
          amount: 1000,
          enableTilt: false,
          playSound: false,
        ),
      );
      await _wait(tester, 1700);

      await tester.drag(find.text('Giao dịch thất bại'), const Offset(0, 60));
      await _wait(tester, 400);
      expect(find.text('Giao dịch thất bại'), findsOneWidget);

      await tester.drag(find.text('Giao dịch thất bại'), const Offset(0, 260));
      await tester.pumpAndSettle();
      expect(find.text('Giao dịch thất bại'), findsNothing);
    });
  });

  group('swipe confirm', () {
    testWidgets('full swipe confirms and returns true', (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showSwipeConfirm(
          c,
          amount: 250000,
          playSound: false,
        ),
      );
      expect(find.text('250.000 ₫'), findsOneWidget);

      await tester.drag(
          find.byIcon(Icons.arrow_forward_rounded), const Offset(900, 0));
      await _wait(tester, 1200);
      await tester.pump(const Duration(milliseconds: 400));

      expect(results, [true]);
    });

    testWidgets('short swipe springs back and keeps dialog open',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showSwipeConfirm(c, amount: 1, playSound: false),
      );
      await tester.drag(
          find.byIcon(Icons.arrow_forward_rounded), const Offset(60, 0));
      await _wait(tester, 600);

      expect(results, isEmpty);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    });

    testWidgets('onConfirm returning false springs back without closing',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showSwipeConfirm(
          c,
          amount: 1,
          playSound: false,
          onConfirm: () async => false,
        ),
      );
      await tester.drag(
          find.byIcon(Icons.arrow_forward_rounded), const Offset(900, 0));
      await _wait(tester, 1000);

      expect(results, isEmpty);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    });
  });

  group('otp', () {
    testWidgets('wrong code shows remaining attempts, right code returns true',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showOtp(
          c,
          playSound: false,
          onVerify: (code) async => code == '123456',
        ),
      );

      await tester.enterText(find.byType(EditableText), '000000');
      await _wait(tester, 300);
      expect(find.text('Mã không đúng. Còn 4 lần thử.'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), '123456');
      await _wait(tester, 1200);
      expect(results, [true]);
    });

    testWidgets('locks after maxAttempts wrong codes', (tester) async {
      await _open(
        tester,
        (c) => AppDialogEngine.showOtp(
          c,
          length: 4,
          maxAttempts: 1,
          playSound: false,
          onVerify: (_) async => false,
        ),
      );

      await tester.enterText(find.byType(EditableText), '1111');
      await _wait(tester, 300);
      expect(find.textContaining('sai quá 1 lần'), findsOneWidget);
    });
  });

  group('biometric', () {
    testWidgets('failure offers retry, retry success returns success',
        (tester) async {
      var attempt = 0;
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showBiometric(
          c,
          playSound: false,
          authenticate: () async => attempt++ > 0,
        ),
      );
      await _wait(tester, 300);
      expect(find.text('Không nhận diện được. Thử lại nhé.'), findsOneWidget);

      await tester.tap(find.text('Thử lại'));
      await _wait(tester, 1200);
      expect(results, [AppBiometricResult.success]);
    });

    testWidgets('after maxAttempts only PIN fallback remains', (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showBiometric(
          c,
          maxAttempts: 1,
          playSound: false,
          authenticate: () async => false,
        ),
      );
      await _wait(tester, 300);

      expect(find.text('Thử lại'), findsNothing);
      await tester.tap(find.text('Dùng mã PIN'));
      await _wait(tester, 400);
      expect(results, [AppBiometricResult.fallback]);
    });
  });

  testWidgets('reward: tapping the gift reveals the amount and claim',
      (tester) async {
    var claimed = false;
    await _open(
      tester,
      (c) => AppDialogEngine.showReward(
        c,
        amount: 15000,
        playSound: false,
        onClaim: () => claimed = true,
      ),
    );
    expect(find.text('Chạm vào hộp quà để mở'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Mở quà'));
    await _wait(tester, 2000);
    expect(find.text('+15.000 ₫'), findsOneWidget);

    await tester.tap(find.text('Nhận ngay'));
    await _wait(tester, 400);
    expect(claimed, isTrue);
  });
}
