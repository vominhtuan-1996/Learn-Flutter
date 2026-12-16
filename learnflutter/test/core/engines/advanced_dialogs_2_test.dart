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

const _people = [
  AppRecipient(
      name: 'Nguyễn Văn An', accountNumber: '0123456789', bankName: 'VCB'),
  AppRecipient(
      name: 'Trần Thị Bình', accountNumber: '1903221188', bankName: 'TCB'),
  AppRecipient(
      name: 'Đặng Quốc Khánh', accountNumber: '5550001112', bankName: 'BIDV'),
];

void main() {
  group('helpers', () {
    test('foldVietnamese strips diacritics and lowercases', () {
      expect(foldVietnamese('Nguyễn Văn Đức'), 'nguyen van duc');
      expect(foldVietnamese('ĐẶNG QUỐC KHÁNH'), 'dang quoc khanh');
    });

    test('maskAccount keeps the last 4 digits', () {
      expect(maskAccount('0123456789'), '•••• 6789');
      expect(maskAccount('123'), '123');
    });

    test('splitEvenly gives the remainder to the first person', () {
      expect(splitEvenly(1000000, 3), [333334, 333333, 333333]);
      expect(splitEvenly(900, 3), [300, 300, 300]);
      expect(splitEvenly(5, 0), isEmpty);
    });
  });

  group('recipient picker', () {
    testWidgets('accent-insensitive search finds and picks a recipient',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showRecipientPicker(c, recipients: _people),
      );
      await tester.enterText(find.byType(TextField), 'dang quoc');
      await _wait(tester, 300);
      expect(find.text('Đặng Quốc Khánh'), findsOneWidget);
      expect(find.text('Nguyễn Văn An'), findsNothing);

      await tester.tap(find.text('Đặng Quốc Khánh'));
      await _wait(tester, 400);
      expect((results.single as AppRecipient?)?.accountNumber, '5550001112');
    });

    testWidgets('search by account digits and empty state', (tester) async {
      await _open(
        tester,
        (c) => AppDialogEngine.showRecipientPicker(c, recipients: _people),
      );
      await tester.enterText(find.byType(TextField), '1903');
      await _wait(tester, 300);
      expect(find.text('Trần Thị Bình'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzz');
      await _wait(tester, 300);
      expect(find.text('Không tìm thấy người nhận'), findsOneWidget);
    });

    testWidgets('swiping a row toggles favorite and reports it',
        (tester) async {
      final changes = <(String, bool)>[];
      await _open(
        tester,
        (c) => AppDialogEngine.showRecipientPicker(
          c,
          recipients: _people,
          onFavoriteChanged: (r, fav) => changes.add((r.name, fav)),
        ),
      );
      await tester.drag(find.text('Trần Thị Bình'), const Offset(-500, 0));
      await _wait(tester, 600);
      expect(changes, [('Trần Thị Bình', true)]);
      expect(find.text('YÊU THÍCH'), findsOneWidget);
    });
  });

  group('bill split', () {
    testWidgets('equal split confirms with shares summing to total',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showBillSplit(
          c,
          total: 900000,
          people: const ['Bạn', 'An', 'Bình'],
        ),
      );
      expect(find.text('Đã chia đủ'), findsOneWidget);
      await tester.tap(find.text('Gửi yêu cầu'));
      await _wait(tester, 400);

      final shares = results.single! as List<AppSplitShare>;
      expect(shares.map((s) => s.amount), [300000, 300000, 300000]);
    });

    testWidgets('custom slider unbalances, spreading remainder fixes it',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showBillSplit(
          c,
          total: 900000,
          people: const ['Bạn', 'An', 'Bình'],
        ),
      );
      await tester.tap(find.text('Tuỳ chỉnh'));
      await _wait(tester, 400);

      // Drag the first slider to the far left → 0 for "Bạn".
      await tester.drag(find.byType(Slider).first, const Offset(-600, 0));
      await _wait(tester, 300);
      expect(find.textContaining('Còn thiếu'), findsOneWidget);
      await tester.tap(find.text('Gửi yêu cầu'));
      await _wait(tester, 200);
      expect(results, isEmpty); // disabled while unbalanced

      await tester.tap(find.text('Chia đều phần còn lại'));
      await _wait(tester, 600);
      expect(find.text('Đã chia đủ'), findsOneWidget);
      await tester.tap(find.text('Gửi yêu cầu'));
      await _wait(tester, 400);
      final shares = results.single! as List<AppSplitShare>;
      expect(shares.fold<int>(0, (a, s) => a + s.amount), 900000);
      expect(shares.first.amount, 0);
    });
  });

  group('session timeout', () {
    testWidgets('auto-expires when the countdown ends', (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showSessionTimeout(
          c,
          countdown: const Duration(seconds: 2),
          haptics: false,
        ),
      );
      expect(find.text('Phiên sắp hết hạn'), findsOneWidget);
      await _wait(tester, 2400);
      expect(results, [AppSessionAction.expired]);
    });

    testWidgets('failed refresh keeps dialog, success returns stay',
        (tester) async {
      var calls = 0;
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showSessionTimeout(
          c,
          countdown: const Duration(seconds: 30),
          haptics: false,
          onStay: () async => ++calls > 1,
        ),
      );
      await tester.tap(find.text('Tiếp tục phiên'));
      await _wait(tester, 300);
      expect(find.textContaining('Không gia hạn được'), findsOneWidget);
      expect(results, isEmpty);

      await tester.tap(find.text('Tiếp tục phiên'));
      await _wait(tester, 400);
      expect(results, [AppSessionAction.stay]);
    });
  });

  group('security alert', () {
    testWidgets('short tap on lock does nothing, a full hold returns false',
        (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showSecurityAlert(
          c,
          device: 'iPhone 15 Pro',
          location: 'Hà Nội',
          haptics: false,
        ),
      );
      final lock = find.text('Không phải tôi — Khoá tài khoản');
      await tester.tap(lock);
      await _wait(tester, 600);
      expect(results, isEmpty);

      final gesture = await tester.startGesture(tester.getCenter(lock));
      await _wait(tester, 1200);
      await gesture.up();
      await _wait(tester, 400);
      expect(results, [false]);
    });

    testWidgets('"Đây là tôi" returns true', (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showSecurityAlert(c,
            device: 'Pixel 9', haptics: false),
      );
      await tester.tap(find.text('Đây là tôi'));
      await _wait(tester, 400);
      expect(results, [true]);
    });
  });

  group('onboarding', () {
    const pages = [
      AppOnboardingPage(title: 'Một', description: 'a', icon: Icons.send),
      AppOnboardingPage(title: 'Hai', description: 'b', icon: Icons.qr_code),
    ];

    testWidgets('Tiếp to the last page, Bắt đầu returns true', (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showOnboarding(c, pages: pages, haptics: false),
      );
      await tester.tap(find.text('Tiếp'));
      await _wait(tester, 700);
      expect(find.text('Bắt đầu'), findsOneWidget);

      await tester.tap(find.text('Bắt đầu'));
      await _wait(tester, 400);
      expect(results, [true]);
    });

    testWidgets('Bỏ qua returns false', (tester) async {
      final results = await _open(
        tester,
        (c) => AppDialogEngine.showOnboarding(c, pages: pages, haptics: false),
      );
      await tester.tap(find.text('Bỏ qua'));
      await _wait(tester, 400);
      expect(results, [false]);
    });
  });
}
