import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/balance_bar_screen/balance_bar_screen.dart';
import 'package:learnflutter/shared/widgets/display/app_animated_amount.dart';
import 'package:learnflutter/shared/widgets/display/balance_bar.dart';
import 'package:learnflutter/shared/widgets/navigation/tab_container.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget home, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ));
    await tester.pumpAndSettle();
  }

  List<num> amounts(WidgetTester tester) => tester
      .widgetList<AppAnimatedAmount>(find.byType(AppAnimatedAmount))
      .map((amount) => amount.value)
      .toList();

  testWidgets('shows both amounts and hides them behind the eye', (tester) async {
    await pump(tester, const BalanceBarScreen());
    expect(amounts(tester), [12450000, 8000000]);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('12.450.000')), findsOneWidget);

    await tester.tap(find.byTooltip('Ẩn số dư'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500)); // The ink never settles.
    expect(find.bySemanticsLabel(RegExp('12.450.000')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Đã ẩn')), findsNWidgets(2));
    for (final amount in find.byType(AppAnimatedAmount).evaluate()) {
      final opacity = amount.findAncestorWidgetOfExactType<Opacity>()!;
      expect(opacity.opacity, 0);
    }

    await tester.tap(find.byTooltip('Hiện số dư'));
    await tester.pumpAndSettle(); // And stops its ticker once revealed.
    expect(find.bySemanticsLabel(RegExp('12.450.000')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('dragging the edge selects the side it favours', (tester) async {
    await pump(tester, const BalanceBarScreen());
    await tester.drag(find.byType(BalanceBarView), const Offset(-90, 0));
    await tester.pumpAndSettle();
    expect(find.text('Du lịch Đà Lạt'), findsOneWidget);
    await tester.drag(find.byType(BalanceBarView), const Offset(90, 0));
    await tester.pumpAndSettle();
    expect(find.text('Lương tháng 12'), findsOneWidget);
  });

  testWidgets('transactions float their amount, other accounts do not', (tester) async {
    await pump(tester, const BalanceBarScreen());
    await tester.tap(find.text('Nhận'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.descendant(of: find.byType(BalanceBarView), matching: find.text('+500.000 ₫')),
        findsOneWidget);
    await tester.pumpAndSettle();
    expect(amounts(tester), [12950000, 8000000]);

    await tester.tap(find.text('Vào quỹ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final bar = find.byType(BalanceBarView);
    expect(find.descendant(of: bar, matching: find.text('-500.000 ₫')), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.text('+500.000 ₫')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(amounts(tester), [12450000, 8500000]);

    await tester.tap(find.text('Đầu tư'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.descendant(of: bar, matching: find.textContaining('+')), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('hidden amounts stay secret during a transaction', (tester) async {
    await pump(tester, const BalanceBarScreen());
    await tester.tap(find.byTooltip('Ẩn số dư'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Nhận'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.descendant(of: find.byType(BalanceBarView), matching: find.text('+500.000 ₫')),
        findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tapping a side widens it and switches the list', (tester) async {
    await pump(tester, const BalanceBarScreen());
    expect(find.text('Lương tháng 12'), findsOneWidget);
    final before = tester.getTopLeft(find.text('Quỹ của tôi')).dx;
    await tester.tap(find.text('Quỹ của tôi'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Quỹ của tôi')).dx, lessThan(before));
    expect(find.text('Du lịch Đà Lạt'), findsOneWidget);
    expect(find.text('Lương tháng 12'), findsNothing);
  });

  testWidgets('changing account updates the amounts', (tester) async {
    await pump(tester, const BalanceBarScreen());
    await tester.tap(find.text('Tiết kiệm'));
    await tester.pumpAndSettle();
    expect(amounts(tester), [250000000, 45500000]);
    expect(find.text('Gửi tiết kiệm'), findsOneWidget);
  });

  testWidgets('swiping the list moves between accounts and stops at the ends', (tester) async {
    await pump(tester, const BalanceBarScreen());
    final list = find.text('Tiền điện');
    await tester.fling(list, const Offset(200, 0), 1000);
    await tester.pumpAndSettle();
    expect(amounts(tester).first, 12450000);
    await tester.fling(list, const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(amounts(tester).first, 250000000);
  });

  testWidgets('the tab panel is filled with its color', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 300,
          height: 200,
          child: TabContainer(
            color: Colors.teal,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            tabs: const [Text('A'), Text('B')],
            children: const [SizedBox.expand(), SizedBox.expand()],
          ),
        ),
      ),
    ));
    expect(
      find.byType(TabFrame),
      paints
        ..path(
          color: Colors.teal,
          style: PaintingStyle.fill,
          // Square corners at the bottom, rounded ones under the unselected tab.
          includes: const [Offset(150, 190), Offset(1, 199), Offset(299, 199)],
          excludes: const [Offset(299, 51), Offset(250, 20)],
        ),
    );
    await tester.tapAt(tester.getTopRight(find.byType(TabFrame)) + const Offset(-0.01, 10));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('digits are measured in the inherited font', (tester) async {
    await pump(
      tester,
      const DefaultTextStyle(
        style: TextStyle(fontSize: 40, height: 2),
        child: Center(
          child: AppAnimatedAmount(value: 7, style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
    );
    // Same height as a plain Text with the same inherited style.
    expect(tester.getSize(find.byType(ClipRect).last).height, 80);
  });

  testWidgets('huge amounts and large fonts do not overflow', (tester) async {
    await pump(
      tester,
      const Scaffold(
        body: BalanceBarView(info: BalanceInfo(balance: 999999999999999, funds: -5000)),
      ),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
