import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnflutter/core/utils/vn_format.dart';
import 'package:learnflutter/features/setting/cubit/setting_cubit.dart';
import 'package:learnflutter/shared/widgets/display/app_animated_amount.dart';
import 'package:learnflutter/shared/widgets/display/app_avatar.dart';
import 'package:learnflutter/shared/widgets/display/app_badge.dart';
import 'package:learnflutter/shared/widgets/buttons/app_button.dart';
import 'package:learnflutter/shared/widgets/display/app_copyable_text.dart';
import 'package:learnflutter/shared/widgets/feedback/app_dialog.dart';
import 'package:learnflutter/shared/widgets/display/app_masked_value.dart';
import 'package:learnflutter/shared/widgets/inputs/app_number_keypad.dart';
import 'package:learnflutter/shared/widgets/navigation/app_segmented_tabs.dart';
import 'package:learnflutter/shared/widgets/feedback/app_shimmer.dart';
import 'package:learnflutter/shared/widgets/feedback/app_skeleton.dart';
import 'package:learnflutter/shared/widgets/buttons/app_swipe_button.dart';
import 'package:learnflutter/shared/widgets/feedback/empty_widget.dart';
import 'package:learnflutter/shared/widgets/inputs/rating_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget child) => BlocProvider(
      create: (_) => SettingThemeCubit(),
      child: MaterialApp(
        home: Scaffold(
            body: Center(
                child:
                    Padding(padding: const EdgeInsets.all(16), child: child))),
      ),
    );

Future<void> _wait(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('vn_format', () {
    test('formatAmount groups thousands', () {
      expect(formatAmount(1250000), '1.250.000');
      expect(formatAmount(999), '999');
    });

    test('initialsOf is grapheme-safe', () {
      expect(initialsOf('Nguyễn Văn An'), 'VA');
      expect(initialsOf('An'), 'AN');
      expect(initialsOf(''), '?');
      expect(initialsOf('😀 Smile'), '😀S');
    });
  });

  group('AppAvatar', () {
    test('same name → same colours, stable across calls', () {
      expect(AppAvatar.colorsFor('Trần An'), AppAvatar.colorsFor('Trần An'));
      expect(AppAvatar.palette, contains(AppAvatar.colorsFor('x')));
    });

    testWidgets('shows initials when no image', (tester) async {
      await tester.pumpWidget(_app(const AppAvatar(name: 'Lê Hoàng Cường')));
      expect(find.text('HC'), findsOneWidget);
    });
  });

  group('AppDialog → engine', () {
    Future<List<bool?>> open(WidgetTester tester) async {
      final results = <bool?>[];
      await tester.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(await AppDialog.confirm(
            context,
            title: 'Xoá?',
            message: 'Không hoàn tác được',
          )),
          child: const Text('open'),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('confirm returns true', (tester) async {
      final results = await open(tester);
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(results, [true]);
    });

    testWidgets('cancel returns false', (tester) async {
      final results = await open(tester);
      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();
      expect(results, [false]);
    });
  });

  testWidgets('RatingBar: drag across stars sets the rating', (tester) async {
    double? last;
    await tester.pumpWidget(
        _app(RatingBar(size: 40, onRatingChanged: (r) => last = r)));
    final bar = tester.getRect(find.byType(RatingBar));
    await tester.dragFrom(
        bar.centerLeft + const Offset(5, 0), Offset(bar.width * 0.7, 0));
    await tester.pump(const Duration(milliseconds: 300));
    expect(last, 4);
  });

  group('AppShimmer', () {
    test('shared phase stays within 0..1', () {
      final p = AppShimmer.phase();
      expect(p, inInclusiveRange(0, 1));
    });

    testWidgets(
        'custom masks the child (ShaderMask), skeleton announces loading',
        (tester) async {
      await tester.pumpWidget(_app(AppSkeleton.list(count: 2)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ShaderMask), findsOneWidget);
      expect(find.bySemanticsLabel('Đang tải'), findsOneWidget);
    });
  });

  group('AppButton', () {
    testWidgets('tap fires, loading blocks taps, exposes button semantics',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(
          _app(AppButton.primary(label: 'Tiếp tục', onTap: () => taps++)));
      await tester.tap(find.bySemanticsLabel('Tiếp tục'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(taps, 1);

      await tester.pumpWidget(_app(AppButton.primary(
        label: 'Tiếp tục',
        isLoading: true,
        onTap: () => taps++,
      )));
      await tester.tap(find.bySemanticsLabel('Tiếp tục'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));
      expect(taps, 1);
    });
  });

  group('AppBadge', () {
    testWidgets('caps the label and announces the count', (tester) async {
      await tester.pumpWidget(
          _app(const AppBadge(count: 120, child: Icon(Icons.mail))));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('99+'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('99\\+ thông báo')), findsOneWidget);
    });

    testWidgets('dot variant has no number', (tester) async {
      await tester
          .pumpWidget(_app(const AppBadge.dot(child: Icon(Icons.mail))));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(Text), findsNothing);
    });
  });

  testWidgets('EmptyWidget action button fires', (tester) async {
    var retried = 0;
    await tester.pumpWidget(_app(EmptyWidget(
      illustration: const Icon(Icons.inbox),
      title: 'Chưa có giao dịch',
      actionLabel: 'Thử lại',
      onAction: () => retried++,
    )));
    await tester.tap(find.text('Thử lại'));
    expect(retried, 1);
  });

  testWidgets('AppAnimatedAmount announces the formatted value',
      (tester) async {
    await tester.pumpWidget(_app(const AppAnimatedAmount(value: 1250000)));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.bySemanticsLabel('1.250.000 ₫'), findsOneWidget);

    await tester
        .pumpWidget(_app(const AppAnimatedAmount(value: 980000, prefix: '+')));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.bySemanticsLabel('+980.000 ₫'), findsOneWidget);
  });

  testWidgets('AppCopyableText copies and flips to a tick', (tester) async {
    String? clip;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clip = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    await tester.pumpWidget(
        _app(const AppCopyableText('0123 4567 89', copyValue: '0123456789')));
    await tester.tap(find.byType(AppCopyableText));
    await tester.pump(const Duration(milliseconds: 300));
    expect(clip, '0123456789');
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    await _wait(tester, 1800);
    expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
  });

  group('AppMaskedValue', () {
    testWidgets('masked by default; failed auth keeps it hidden',
        (tester) async {
      await tester.pumpWidget(_app(AppMaskedValue(
        value: '1.250.000 ₫',
        authenticate: () async => false,
      )));
      expect(find.text('•.•••.••• ₫'), findsOneWidget);
      await tester.tap(find.byTooltip('Hiện'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('•.•••.••• ₫'), findsOneWidget);
    });

    testWidgets('successful auth reveals, then auto-hides', (tester) async {
      await tester.pumpWidget(_app(AppMaskedValue(
        value: '1.250.000 ₫',
        revealFor: const Duration(seconds: 2),
        authenticate: () async => true,
      )));
      await tester.tap(find.byTooltip('Hiện'));
      await _wait(tester, 800);
      expect(find.text('1.250.000 ₫'), findsOneWidget);
      await _wait(tester, 2000);
      expect(find.text('•.•••.••• ₫'), findsOneWidget);
    });
  });

  testWidgets('AppSegmentedTabs reports taps on other tabs only',
      (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_app(AppSegmentedTabs(
      tabs: const ['Tất cả', 'Thu', 'Chi'],
      selectedIndex: 0,
      onChanged: taps.add,
      haptics: false,
    )));
    await tester.tap(find.text('Chi'));
    await tester.tap(find.text('Tất cả'));
    expect(taps, [2]);
  });

  testWidgets('AppSwipeButton completes on a full swipe', (tester) async {
    var done = 0;
    await tester.pumpWidget(_app(AppSwipeButton(
      playSound: false,
      haptics: false,
      onCompleted: () => done++,
    )));
    await tester.drag(
        find.byIcon(Icons.arrow_forward_rounded), const Offset(800, 0));
    await _wait(tester, 800);
    expect(done, 1);
  });

  testWidgets('AppNumberKeypad: keys, backspace, long-press clear',
      (tester) async {
    final keys = <String>[];
    var back = 0, clear = 0;
    await tester.pumpWidget(_app(AppNumberKeypad(
      onKey: keys.add,
      onBackspace: () => back++,
      onClear: () => clear++,
    )));
    await tester.tap(find.bySemanticsLabel('7'));
    await tester.tap(find.bySemanticsLabel('000'));
    await tester.tap(find.bySemanticsLabel('Xoá'));
    await tester.longPress(find.bySemanticsLabel('Xoá'));
    expect(keys, ['7', '000']);
    expect(back, 1);
    expect(clear, 1);
  });
}
