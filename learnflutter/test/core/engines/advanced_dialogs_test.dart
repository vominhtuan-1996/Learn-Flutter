import 'dart:async';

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
  group('readVndAmount', () {
    test('reads common amounts the way VN banks print them', () {
      expect(readVndAmount(0), 'Không đồng');
      expect(readVndAmount(21), 'Hai mươi mốt đồng');
      expect(readVndAmount(105), 'Một trăm lẻ năm đồng');
      expect(readVndAmount(15000), 'Mười lăm nghìn đồng');
      expect(readVndAmount(1250000), 'Một triệu hai trăm năm mươi nghìn đồng');
      expect(readVndAmount(1005000), 'Một triệu không trăm lẻ năm nghìn đồng');
      expect(readVndAmount(2000000000), 'Hai tỷ đồng');
      expect(readVndAmount(10010), 'Mười nghìn không trăm mười đồng');
    });
  });

  group('amount input', () {
    testWidgets('keypad builds the amount and confirm returns it',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showAmountInput(c, balance: 1000000),
      );
      for (final k in ['2', '5', '000']) {
        await tester.tap(find.bySemanticsLabel(k));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await _wait(tester, 300);
      expect(find.text('25.000 ₫'), findsOneWidget);
      expect(find.text('Hai mươi lăm nghìn đồng'), findsOneWidget);

      await tester.tap(find.text('Tiếp tục'));
      await _wait(tester, 400);
      expect(results, [25000]);
    });

    testWidgets('over balance shows error and disables confirm',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showAmountInput(c, balance: 100000),
      );
      await tester.tap(find.text('500K'));
      await _wait(tester, 400);

      expect(find.text('Vượt quá số dư khả dụng'), findsOneWidget);
      await tester.tap(find.text('Tiếp tục'));
      await _wait(tester, 300);
      expect(results, isEmpty);
    });

    testWidgets('long-press backspace clears everything', (tester) async {
      await _open(tester, (c) => AppDialogEngine.showAmountInput(c));
      await tester.tap(find.text('1Tr'));
      await _wait(tester, 200);
      await tester.longPress(find.bySemanticsLabel('Xoá'));
      await _wait(tester, 300);
      expect(find.text('0 ₫'), findsOneWidget);
    });
  });

  group('qr', () {
    testWidgets('expires, then refresh brings a new countdown', (tester) async {
      var refreshed = 0;
      await _open(
        tester,
        (c) => AppDialogEngine.showQr(
          c,
          data: 'demo',
          expiresIn: const Duration(seconds: 2),
          onRefresh: () async {
            refreshed++;
            return 'demo-2';
          },
        ),
      );
      expect(find.textContaining('Hết hạn sau'), findsOneWidget);

      await _wait(tester, 2600);
      expect(find.text('Mã đã hết hạn'), findsOneWidget);

      await tester.tap(find.text('Làm mới'));
      await _wait(tester, 800);
      expect(refreshed, 1);
      expect(find.text('Mã đã hết hạn'), findsNothing);
      expect(find.textContaining('Hết hạn sau'), findsOneWidget);
      // Close so the periodic countdown timer is cancelled.
      await tester.tap(find.byTooltip('Đóng'));
      await _wait(tester, 400);
    });
  });

  group('timeline', () {
    const steps = [
      AppTimelineStep('Tạo lệnh'),
      AppTimelineStep('Ngân hàng'),
      AppTimelineStep('Hoàn tất'),
    ];

    testWidgets('all steps done → Hoàn tất returns true', (tester) async {
      final events = StreamController<AppTimelineEvent>();
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showTimeline(
          c,
          steps: steps,
          events: events.stream,
          playSound: false,
        ),
      );
      expect(find.text('Đang xử lý'), findsOneWidget);

      events.add(const AppTimelineEvent(1, AppTimelineStepStatus.active,
          note: 'Đang chờ'));
      await _wait(tester, 300);
      expect(find.text('Đang chờ'), findsOneWidget);

      // Jumping to the last step marks earlier ones done.
      events.add(const AppTimelineEvent(2, AppTimelineStepStatus.done));
      await _wait(tester, 600);
      expect(find.text('Hoàn tất'), findsNWidgets(3)); // step, chip, button

      await tester.tap(find.widgetWithText(FilledButton, 'Hoàn tất'));
      await _wait(tester, 400);
      expect(results, [true]);
      unawaited(events.close());
    });

    testWidgets('failed step shows note and returns false', (tester) async {
      final events = StreamController<AppTimelineEvent>();
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showTimeline(
          c,
          steps: steps,
          events: events.stream,
          playSound: false,
        ),
      );
      events.add(const AppTimelineEvent(1, AppTimelineStepStatus.failed,
          note: 'Bị từ chối'));
      await _wait(tester, 600);

      expect(find.text('Thất bại'), findsOneWidget);
      expect(find.text('Bị từ chối'), findsOneWidget);
      await tester.tap(find.text('Đóng'));
      await _wait(tester, 400);
      expect(results, [false]);
      unawaited(events.close());
    });
  });

  group('rating', () {
    testWidgets('5 stars shows positive tags and submit returns rating',
        (tester) async {
      int? sentRating;
      List<String>? sentTags;
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showRating(
          c,
          onSubmit: (r, tags, _) async {
            sentRating = r;
            sentTags = tags;
          },
        ),
      );
      await tester.tap(find.bySemanticsLabel('5 sao'));
      await _wait(tester, 500);
      expect(find.text('Nhanh chóng'), findsOneWidget);
      expect(find.text('Chậm'), findsNothing);

      await tester.tap(find.text('Nhanh chóng'));
      await _wait(tester, 200);
      await tester.tap(find.text('Gửi đánh giá'));
      await _wait(tester, 2200);

      expect(sentRating, 5);
      expect(sentTags, ['Nhanh chóng']);
      expect(results, [5]);
    });

    testWidgets('low rating shows negative tags; skip returns null',
        (tester) async {
      final results = await _open(tester, (c) => AppDialogEngine.showRating(c));
      await tester.tap(find.bySemanticsLabel('2 sao'));
      await _wait(tester, 500);
      expect(find.text('Chậm'), findsOneWidget);

      await tester.tap(find.text('Để sau'));
      await _wait(tester, 400);
      expect(results, [null]);
    });
  });
}
