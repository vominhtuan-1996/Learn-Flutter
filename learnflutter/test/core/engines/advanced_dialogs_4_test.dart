import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';

/// Pumps an app with a button that runs [show] and records its result.
/// These dialogs loop animations → never pumpAndSettle while open.
Future<List<Object?>> _open(
  WidgetTester tester,
  Future<Object?> Function(BuildContext context) show,
) async {
  final results = <Object?>[];
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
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

const _currencies = [
  AppCurrency(code: 'USD', name: 'Đô la Mỹ', flag: '🇺🇸', rateToVnd: 25000),
  AppCurrency(code: 'VND', name: 'Việt Nam Đồng', flag: '🇻🇳', rateToVnd: 1),
  AppCurrency(code: 'EUR', name: 'Euro', flag: '🇪🇺', rateToVnd: 27500),
];

const _wheel = [
  AppWheelSegment('A', color: Colors.red),
  AppWheelSegment('B', color: Colors.green),
  AppWheelSegment('C', color: Colors.blue),
  AppWheelSegment('D', color: Colors.orange),
];

void main() {
  group('loan math', () {
    test('reducing-balance payment matches the annuity formula', () {
      // 100M, 12 months, 12%/yr → r = 1%/month → 8.884.879₫ (standard table value).
      expect(loanMonthlyPayment(100000000, 12, 12).round(), 8884879);
    });

    test('flat-rate payment = principal/n + principal·r', () {
      expect(
        loanMonthlyPayment(120000000, 12, 12, method: AppLoanMethod.flat)
            .round(),
        11200000,
      );
    });

    test('zero interest splits evenly', () {
      expect(loanMonthlyPayment(1200000, 12, 0), 100000);
    });

    test('schedule pays the balance down to zero', () {
      final rows = loanSchedule(100000000, 12, 12);
      expect(rows.length, 12);
      expect(rows.last.balance, closeTo(0, 1));
      final principal = rows.fold<double>(0, (a, r) => a + r.principal);
      expect(principal, closeTo(100000000, 1));
      // Interest shrinks over time on a reducing balance.
      expect(rows.first.interest, greaterThan(rows.last.interest));
    });
  });

  group('currency helpers', () {
    test('convertCurrency goes through VND', () {
      expect(convertCurrency(100, 25000, 1), 2500000);
      expect(convertCurrency(2500000, 1, 25000), 100);
      expect(convertCurrency(10, 27500, 25000), closeTo(11, 1e-9));
    });

    test('formatCurrencyAmount: VND no decimals, others 2', () {
      expect(formatCurrencyAmount(2500000, 'VND'), '2.500.000');
      expect(formatCurrencyAmount(1234.5, 'USD'), '1.234,50');
    });
  });

  group('wheel math', () {
    test('target angle centres the requested segment under the pointer', () {
      for (final n in [4, 6, 8]) {
        for (var i = 0; i < n; i++) {
          final a = wheelTargetAngle(1.234, i, n);
          expect(wheelIndexAt(a, n), i, reason: 'n=$n i=$i');
          expect(a - 1.234, greaterThanOrEqualTo(6 * math.pi * 2));
        }
      }
    });

    test('index at rest is segment 0 under the pointer', () {
      expect(wheelIndexAt(-0.01, 4), 0);
    });
  });

  group('loan dialog', () {
    testWidgets('changing term updates payment and confirm returns quote',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showLoanCalculator(
          c,
          initialAmount: 100000000,
          initialRate: 12,
          initialTerm: 12,
          haptics: false,
        ),
      );
      await _wait(tester, 500);
      expect(find.text('8.884.879 ₫'), findsOneWidget);

      await tester.tap(find.text('Lãi phẳng'));
      await _wait(tester, 500);
      expect(find.text('9.333.333 ₫'), findsOneWidget);

      // Button sits below the fold of the scrolling dialog.
      await tester.ensureVisible(find.text('Đăng ký vay'));
      await tester.tap(find.text('Đăng ký vay'));
      await _wait(tester, 400);
      final q = results.single! as AppLoanQuote;
      expect(q.amount, 100000000);
      expect(q.months, 12);
      expect(q.method, AppLoanMethod.flat);
      expect(q.monthlyPayment, 9333333);
    });
  });

  group('exchange dialog', () {
    testWidgets('converts, swaps, and reacts to live rates', (tester) async {
      final rates = StreamController<Map<String, double>>();
      await _open(
        tester,
        (c) => AppDialogEngine.showExchange(
          c,
          currencies: _currencies,
          rates: rates.stream,
          haptics: false,
        ),
      );
      expect(find.text('2.500.000'), findsOneWidget);
      expect(find.text('1 USD = 25.000 VND'), findsOneWidget);

      rates.add({'USD': 26000});
      await _wait(tester, 400);
      expect(find.text('1 USD = 26.000 VND'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_drop_up_rounded), findsOneWidget);

      await tester.tap(find.byTooltip('Đảo chiều'));
      await _wait(tester, 700);
      expect(find.text('1 VND = 0,00 USD'), findsOneWidget);
      unawaited(rates.close());
    });
  });

  group('scratch card', () {
    testWidgets('scratching enough area auto-reveals and enables claim',
        (tester) async {
      var revealed = 0;
      await _open(
        tester,
        (c) => AppDialogEngine.showScratchCard(
          c,
          playSound: false,
          haptics: false,
          onRevealed: () => revealed++,
        ),
      );
      final foil = find.bySemanticsLabel('Lớp cào. Chạm hai lần để mở');
      final box = tester.getRect(foil);
      // Zig-zag across the whole card.
      final gesture =
          await tester.startGesture(box.topLeft + const Offset(5, 5));
      for (double y = 5; y < box.height; y += 18) {
        await gesture.moveTo(box.topLeft + Offset(box.width - 5, y));
        await gesture.moveTo(box.topLeft + Offset(5, y + 9));
      }
      await gesture.up();
      await _wait(tester, 1500);

      expect(revealed, 1);
      expect(find.text('Chúc mừng bạn!'), findsOneWidget);
      await tester.tap(find.text('Nhận quà'));
      await _wait(tester, 400);
      expect(find.text('Chúc mừng bạn!'), findsNothing);
    });

    testWidgets('a small scratch does not reveal', (tester) async {
      await _open(
        tester,
        (c) => AppDialogEngine.showScratchCard(c,
            playSound: false, haptics: false),
      );
      final box =
          tester.getRect(find.bySemanticsLabel('Lớp cào. Chạm hai lần để mở'));
      await tester.dragFrom(box.center, const Offset(40, 0));
      await _wait(tester, 800);
      expect(find.text('Chúc mừng bạn!'), findsNothing);
    });
  });

  group('lucky wheel', () {
    testWidgets('lands on the server-chosen segment and returns it',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showLuckyWheel(
          c,
          segments: _wheel,
          playSound: false,
          haptics: false,
          pickWinner: () async => 2,
        ),
      );
      await tester.tap(find.bySemanticsLabel('Quay'));
      await _wait(tester, 6000);
      expect(find.text('Bạn nhận được: C'), findsOneWidget);

      await tester.tap(find.text('Nhận thưởng'));
      await _wait(tester, 400);
      expect(results, [2]);
    });

    testWidgets('server error shows a retry message, no spin', (tester) async {
      await _open(
        tester,
        (c) => AppDialogEngine.showLuckyWheel(
          c,
          segments: _wheel,
          playSound: false,
          haptics: false,
          pickWinner: () async => throw Exception('down'),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Quay'));
      await _wait(tester, 400);
      expect(find.textContaining('Không lấy được kết quả'), findsOneWidget);
    });
  });
}
