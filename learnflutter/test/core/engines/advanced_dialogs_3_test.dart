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
  tester.view.physicalSize =
      const Size(1170, 2532); // iPhone-ish, room for tall dialogs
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

const _card = AppCardInfo(
  holder: 'Nguyen Van A',
  number: '4111 2222 3333 4444',
  expiry: '08/29',
  cvv: '987',
);

void main() {
  group('helpers', () {
    test('spendingChange computes percent vs previous', () {
      expect(spendingChange(120, 100), 20);
      expect(spendingChange(80, 100), -20);
      expect(spendingChange(50, null), isNull);
      expect(spendingChange(50, 0), isNull);
    });

    test('card number masking and grouping', () {
      expect(maskCardNumber('4111 2222 3333 4444'), '•••• •••• •••• 4444');
      expect(groupCardNumber('4111222233334444'), '4111 2222 3333 4444');
    });

    test('date presets relative to a fixed today', () {
      final today = DateTime(2026, 12, 16);
      final last7 = AppDateRangePreset.last7Days.build(today);
      expect(last7.start, DateTime(2026, 12, 10));
      expect(last7.end, DateTime(2026, 12, 16));

      final lastMonth = AppDateRangePreset.lastMonth.build(today);
      expect(lastMonth.start, DateTime(2026, 11, 1));
      expect(lastMonth.end, DateTime(2026, 11, 30));

      // January → previous December crosses the year.
      final jan = AppDateRangePreset.lastMonth.build(DateTime(2027, 1, 5));
      expect(jan.start, DateTime(2026, 12, 1));
      expect(jan.end, DateTime(2026, 12, 31));
    });
  });

  group('savings goal', () {
    testWidgets('deposit raises saved amount and returns total deposited',
        (tester) async {
      final deposits = <int>[];
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showSavingsGoal(
          c,
          goalName: 'Du lịch',
          target: 1000000,
          saved: 400000,
          playSound: false,
          onDeposit: (a) async {
            deposits.add(a);
            return true;
          },
        ),
      );
      await _wait(tester, 1200);
      expect(find.text('40%'), findsOneWidget);

      await tester.tap(find.text('100.000'));
      await _wait(tester, 2000);
      expect(deposits, [100000]);
      // Jar shows 50% and the 50% milestone badge has the same label.
      expect(find.text('50%'), findsNWidgets(2));

      await tester.tap(find.text('Xong'));
      await _wait(tester, 400);
      expect(results, [100000]);
    });

    testWidgets('reaching the target shows completion', (tester) async {
      await _open(
        tester,
        (c) => AppDialogEngine.showSavingsGoal(
          c,
          goalName: 'Gần xong',
          target: 1000000,
          saved: 950000,
          playSound: false,
        ),
      );
      await tester.tap(find.text('50.000'));
      await _wait(tester, 2500);
      expect(find.text('Hoàn thành mục tiêu! 🎉'), findsOneWidget);
    });
  });

  group('spending insight', () {
    testWidgets('shows total, overall change and expands a category',
        (tester) async {
      await _open(
        tester,
        (c) => AppDialogEngine.showSpendingInsight(
          c,
          categories: const [
            AppSpendingCategory(
                name: 'Ăn uống',
                amount: 600000,
                previous: 500000,
                icon: Icons.restaurant,
                color: Colors.orange),
            AppSpendingCategory(
                name: 'Di chuyển',
                amount: 400000,
                previous: 500000,
                icon: Icons.directions_car,
                color: Colors.blue),
          ],
        ),
      );
      await _wait(tester, 1200);
      expect(find.text('1.000.000 ₫'), findsOneWidget);
      expect(find.text('0.0%'), findsOneWidget); // 1.000.000 vs 1.000.000

      await tester.tap(find.text('Ăn uống'));
      await _wait(tester, 600);
      expect(find.text('Kỳ trước'), findsOneWidget);
      // +20% (Ăn uống) and -20% (Di chuyển) render the same label with different arrows.
      expect(find.text('20%'), findsNWidgets(2));
      expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
      expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
    });
  });

  group('date range', () {
    testWidgets('tapping end before start swaps, apply returns the range',
        (tester) async {
      final results = await _open(
        tester,
        (c) => _showDate(c, today: DateTime(2026, 12, 16)),
      );
      await tester.tap(find.bySemanticsLabel('12/12/2026'));
      await _wait(tester, 250);
      await tester.tap(find.bySemanticsLabel('08/12/2026'));
      await _wait(tester, 250);
      expect(find.text('08/12/2026 – 12/12/2026 • 5 ngày'), findsOneWidget);

      await tester.tap(find.text('Áp dụng'));
      await _wait(tester, 400);
      final r = results.single! as DateTimeRange;
      expect(r.start, DateTime(2026, 12, 8));
      expect(r.end, DateTime(2026, 12, 12));
    });

    testWidgets('preset jumps to its month and selects the range',
        (tester) async {
      final results = await _open(
        tester,
        (c) => _showDate(c, today: DateTime(2026, 12, 16)),
      );
      // The chip row scrolls horizontally — bring the last preset into view.
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Tháng trước'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Tháng trước'));
      await _wait(tester, 500);
      expect(find.text('Tháng 11, 2026'), findsOneWidget);

      await tester.tap(find.text('Áp dụng'));
      await _wait(tester, 400);
      final r = results.single! as DateTimeRange;
      expect(r.start, DateTime(2026, 11, 1));
      expect(r.end, DateTime(2026, 11, 30));
    });

    testWidgets('days after lastDate cannot be picked', (tester) async {
      await _open(tester, (c) => _showDate(c, today: DateTime(2026, 12, 16)));
      await tester.tap(find.bySemanticsLabel('20/12/2026'));
      await _wait(tester, 250);
      expect(find.text('Chọn ngày bắt đầu'), findsOneWidget);
    });
  });

  group('card controls', () {
    testWidgets('number stays masked until authenticate succeeds',
        (tester) async {
      var allow = false;
      await _open(
        tester,
        (c) => AppDialogEngine.showCardControls(
          c,
          card: _card,
          haptics: false,
          authenticate: () async => allow,
        ),
      );
      expect(find.text('•••• •••• •••• 4444'), findsOneWidget);

      await tester.tap(find.text('Hiện số thẻ'));
      await _wait(tester, 300);
      expect(find.text('•••• •••• •••• 4444'), findsOneWidget);

      allow = true;
      await tester.tap(find.text('Hiện số thẻ'));
      await _wait(tester, 1000);
      expect(find.text('4111 2222 3333 4444'), findsOneWidget);

      // Auto-hides after revealFor (10s default).
      await _wait(tester, 10200);
      expect(find.text('•••• •••• •••• 4444'), findsOneWidget);
    });

    testWidgets('freeze + limit change returns new settings', (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showCardControls(
          c,
          card: _card,
          haptics: false,
          limit: 10000000,
        ),
      );
      await tester.tap(find.byType(Switch));
      await _wait(tester, 600);
      expect(find.text('Thẻ đang tạm khoá'), findsOneWidget);

      await tester.tap(find.text('Lưu thay đổi'));
      await _wait(tester, 400);
      final s = results.single! as AppCardSettings;
      expect(s.frozen, isTrue);
      expect(s.limit, 10000000);
    });
  });
}

Future<DateTimeRange?> _showDate(BuildContext c, {required DateTime today}) {
  return showGeneralDialog<DateTimeRange>(
    context: c,
    barrierDismissible: false,
    pageBuilder: (_, __, ___) => AppDateRangeDialog(
      today: today,
      lastDate: today,
      haptics: false,
    ),
  );
}
