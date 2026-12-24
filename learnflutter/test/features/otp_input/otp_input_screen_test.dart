import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnflutter/features/otp_input/otp_input_screen.dart';
import 'package:learnflutter/features/otp_input/otp_keypad.dart';
import 'package:learnflutter/features/otp_input/otp_value_bar.dart';
import 'package:learnflutter/shared/widgets/inputs/otp_effects.dart';
import 'package:learnflutter/shared/widgets/inputs/otp_input.dart';

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> run(WidgetTester tester, int milliseconds) async {
    for (var i = 0; i < milliseconds; i += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> enter(WidgetTester tester, String code) async {
    await tester.enterText(find.byType(EditableText), code);
    await run(tester, 2200);
  }

  OtpInput input(WidgetTester tester) => tester.widget(find.byType(OtpInput));

  testWidgets('the right code, typed by the demo, succeeds', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OtpInputScreen()));
    await tester.tap(find.text('Điền mã đúng'));
    await run(tester, 1200);
    expect(find.text('Đang kiểm tra…'), findsOneWidget);
    await run(tester, 1500);
    expect(find.text('Xác thực thành công'), findsOneWidget);
    expect(input(tester).controller!.text, '123456');
  });

  testWidgets('wrong codes clear, count down and lock', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OtpInputScreen()));
    await enter(tester, '000000');
    expect(find.text('Mã không đúng. Còn 2 lần thử.'), findsOneWidget);
    expect(input(tester).controller!.text, isEmpty);
    await enter(tester, '000000');
    await enter(tester, '000000');
    expect(find.textContaining('Sai quá 3 lần'), findsOneWidget);
    await tester.tap(find.text('Làm lại'));
    await run(tester, 300);
    await enter(tester, '123456');
    expect(find.text('Xác thực thành công'), findsOneWidget);
  });

  testWidgets('a restart drops the check that is under way', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OtpInputScreen()));
    await tester.enterText(find.byType(EditableText), '123456');
    await run(tester, 300);
    await tester.tap(find.text('Làm lại'));
    await run(tester, 2000);
    expect(input(tester).status, OtpStatus.editing);
  });

  testWidgets('resend opens after the countdown', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OtpInputScreen()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Gửi lại mã sau 29s'), findsOneWidget);
    for (var i = 0; i < 29; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Gửi lại mã'));
    await tester.pump();
    expect(find.text('Gửi lại mã sau 30s'), findsOneWidget);
  });

  testWidgets('every option works on a small phone, letters turn into capitals', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: OtpInputScreen()));
    for (final option in [
      'Gạch chân', 'Tròn', 'Nền màu', 'Trượt', 'Lật', 'Rơi xuống', 'Mờ nhoè', //
      'Xoay', 'Mờ dần', 'Không', 'Gợn sóng', 'Quét sáng', 'Sóng lan',
      'Lật vòng', 'Pháo hoa', //
      'Giải mã', 'Viền chạy', 'Gộp thành dấu tích', 'Rơi rụng',
      'Gợn vòng khi nhập', //
      'Văng ra', 'Nhiễu sóng', 'Ô đang nhập phát sáng', 'Rung nhẹ khi nhập', //
      '4', '5', '8', 'Tím', 'Ẩn ký tự', 'Hiện thoáng qua rồi mới ẩn',
      'Chia đôi bằng gạch nối',
      'Cho nhập chữ cái',
    ]) {
      await tester.ensureVisible(find.text(option));
      await tester.pump();
      await tester.tap(find.text(option));
      await run(tester, 1700);
      expect(tester.takeException(), isNull, reason: option);
      expect(input(tester).status, OtpStatus.editing, reason: option);
    }
    expect(input(tester).groupSize, 4);
    await enter(tester, 'a1b2c3d4');
    expect(find.text('Xác thực thành công'), findsOneWidget);
  });

  testWidgets('keeps text and focus through every status, and stands still on request',
      (tester) async {
    Future<void> show(OtpStatus status, {bool still = false}) => tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: still),
              child: Scaffold(body: OtpInput(status: status, autofocus: true)),
            ),
          ),
        );
    await show(OtpStatus.editing);
    await tester.enterText(find.byType(EditableText), '123');
    for (final status in OtpStatus.values) {
      await show(status);
      await run(tester, 600);
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, '123', reason: '$status');
      expect(field.focusNode.hasFocus, isTrue, reason: '$status');
    }
    await show(OtpStatus.verifying, still: true);
    await tester.pump(const Duration(seconds: 1));
    final fade = find
        .descendant(of: find.byKey(const ValueKey('otp-cell-0')), matching: find.byType(Opacity))
        .first;
    expect(tester.widget<Opacity>(fade).opacity, 1);
  });

  test('every effect starts and ends with the cells in place', () {
    void check(String name, OtpPose Function(int index, double t) pose) {
      for (final t in [0.0, 1.0]) {
        for (var i = 0; i < 6; i++) {
          final at = pose(i, t);
          final off = at.matrix.clone()..sub(const OtpPose().matrix);
          expect(off.storage.every((x) => x.abs() < 1e-3), isTrue, reason: '$name $i at $t');
          expect(at.opacity, closeTo(1, 1e-9), reason: name);
          expect(at.light, closeTo(0, 1e-9), reason: name);
        }
      }
    }

    for (final e in OtpVerifyEffect.values) {
      check('$e', (i, t) => verifyPose(e, i, 6, t));
    }
    for (final e in OtpSuccessEffect.values) {
      check('$e', (i, t) => successPose(e, i, 6, t));
    }
    for (final e in OtpErrorEffect.values) {
      check('$e', (i, t) => errorPose(e, i, 6, t));
    }
  });

  testWidgets('a hidden code shows each character for a moment, and is not read out',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: OtpInput(obscure: true, peek: true))),
    );
    await tester.enterText(find.byType(EditableText), '7');
    await run(tester, 300);
    Finder inCell(String text) =>
        find.descendant(of: find.byKey(const ValueKey('otp-cell-0')), matching: find.text(text));
    expect(inCell('7'), findsOneWidget);
    await run(tester, 1000);
    expect(inCell('7'), findsNothing);
    expect(inCell('•'), findsOneWidget);
    final data = tester.getSemantics(find.bySemanticsLabel('Mã 6 ký tự')).getSemanticsData();
    expect(data.value, isEmpty);
    semantics.dispose();
  });

  testWidgets('scramble ends on the typed character, and never scrambles a hidden one',
      (tester) async {
    final cell = find.byKey(const ValueKey('otp-cell-0'));
    Set<String?> texts() => tester
        .widgetList<Text>(find.descendant(of: cell, matching: find.byType(Text)))
        .map((text) => text.data)
        .toSet();
    for (final obscure in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OtpInput(
              key: ValueKey(obscure),
              obscure: obscure,
              entry: OtpEntry.scramble,
              ripple: true,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(EditableText), '7');
      final seen = <String?>{};
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        seen.addAll(texts());
      }
      await run(tester, 300);
      expect(texts(), {obscure ? '•' : '7'});
      expect(seen.any((text) => RegExp(r'^\d$').hasMatch(text!) && text != '7'), !obscure);
    }
  });

  testWidgets('the keypad types, erases and can be shuffled', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OtpInputScreen()));
    for (final option in ['Bàn phím riêng của app', 'Xáo vị trí phím']) {
      await tester.ensureVisible(find.text(option));
      await tester.pump();
      await tester.tap(find.text(option));
      await run(tester, 300);
    }
    Finder key(String text) =>
        find.descendant(of: find.byType(OtpKeypad), matching: find.text(text));
    for (var digit = 0; digit < 10; digit++) {
      expect(key('$digit'), findsOneWidget);
    }
    await tester.tap(key('9'));
    await tester.pump();
    await tester.tap(find.byTooltip('Xoá'));
    await tester.pump();
    expect(input(tester).controller!.text, isEmpty);
    for (final digit in '123456'.split('')) {
      await tester.tap(key(digit));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await run(tester, 2200);
    expect(find.text('Xác thực thành công'), findsOneWidget);
  });

  testWidgets('the typed code shows on top of the keyboard', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: OtpInputScreen()));
    final bar = find.byType(OtpValueBar);
    Finder inBar(String text) => find.descendant(of: bar, matching: find.text(text));
    expect(bar, findsNothing); // No keyboard, no bar.
    await tester.enterText(find.byType(EditableText), '12');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await run(tester, 400);
    expect(inBar('1'), findsOneWidget);
    expect(inBar('_'), findsNWidgets(4));
    expect(inBar('2/6'), findsOneWidget);
    expect(tester.getBottomLeft(bar).dy, 568 - 260);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Xong'));
    tester.view.viewInsets = FakeViewPadding.zero;
    await run(tester, 400);
    expect(bar, findsNothing);

    // A hidden code stays hidden here too.
    await tester.ensureVisible(find.text('Ẩn ký tự'));
    await tester.pump();
    await tester.tap(find.text('Ẩn ký tự'));
    await tester.showKeyboard(find.byType(EditableText));
    await run(tester, 400);
    expect(inBar('1'), findsNothing);
    expect(inBar('•'), findsNWidgets(2));
  });
}
