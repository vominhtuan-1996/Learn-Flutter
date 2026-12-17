import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/component_demos/sliver_app_menu_screen.dart';

void main() {
  final opened = <String?>[];
  setUp(opened.clear);

  Future<void> pump(WidgetTester tester,
      {Size size = const Size(390, 700), double text = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 20);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
        child: child!,
      ),
      onGenerateRoute: (settings) {
        if (settings.name != '/') opened.add(settings.name);
        return MaterialPageRoute(
          builder: (_) => settings.name == '/'
              ? const SliverAppMenuScreen()
              : const Scaffold(body: Text('opened')),
        );
      },
    ));
  }

  ScrollPosition position(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  bool isActive(WidgetTester tester, String chip) => tester
      .widget<ChoiceChip>(find.ancestor(of: find.text(chip), matching: find.byType(ChoiceChip)))
      .selected;

  final page = find.byType(CustomScrollView);

  testWidgets('items and actions open their screens', (tester) async {
    await pump(tester);
    await tester.tap(find.text('OpenStreetMap'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('opened'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quét QR'));
    await tester.pumpAndSettle();
    expect(opened, ['flutter_map_osm_screen', 'qr_code_screen']);
  });

  testWidgets('search ignores accents and can be cleared', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'ban do off');
    await tester.pump();
    expect(find.text('Bản đồ offline'), findsOneWidget);
    expect(find.text('OpenStreetMap'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('Không tìm thấy chức năng phù hợp'), findsOneWidget);
    await tester.tap(find.byTooltip('Xoá từ khoá'));
    await tester.pump();
    expect(find.text('OpenStreetMap'), findsOneWidget);
  });

  testWidgets('a half folded header snaps open or shut', (tester) async {
    await pump(tester);
    await tester.drag(page, const Offset(0, -40));
    await tester.pumpAndSettle();
    expect(position(tester).pixels, 0);
    await tester.drag(page, const Offset(0, -95));
    await tester.pumpAndSettle();
    expect(position(tester).pixels, 96);
  });

  testWidgets('folded actions fit the toolbar without touching and still work', (tester) async {
    for (final width in [320.0, 390.0, 800.0]) {
      await pump(tester, size: Size(width, 500));
      await tester.drag(page, const Offset(0, -220));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Rect? before = tester.getRect(find.byTooltip('Tìm kiếm'));
      for (final icon in [
        Icons.qr_code_scanner_rounded,
        Icons.chat_rounded,
        Icons.settings_rounded,
        Icons.notifications_rounded,
      ]) {
        final rect = tester.getRect(find.byIcon(icon).first);
        expect(rect.left, greaterThanOrEqualTo(before!.right - 14), reason: '$icon at $width');
        before = rect;
      }
      await tester.tap(find.byIcon(Icons.settings_rounded).first);
      await tester.pumpAndSettle();
      expect(opened.last, 'setting_screen');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the folded search icon unfolds the header and focuses the field', (tester) async {
    await pump(tester);
    await tester.drag(page, const Offset(0, -220));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tìm kiếm'));
    await tester.pumpAndSettle();
    expect(position(tester).pixels, 0);
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
  });

  testWidgets('chips scroll to their group and follow the page', (tester) async {
    await pump(tester, size: const Size(390, 560));
    expect(isActive(tester, 'Bản đồ'), isTrue);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tài chính'));
    await tester.pumpAndSettle();
    expect(isActive(tester, 'Tài chính'), isTrue);
    final title =
        find.descendant(of: find.byType(SliverToBoxAdapter), matching: find.text('Tài chính'));
    // Just below the folded header (44 + 56 + 80 + 12) and the chips (56).
    expect(tester.getTopLeft(title).dy, inInclusiveRange(248, 280));

    await tester.fling(page, const Offset(0, -2000), 4000);
    await tester.pumpAndSettle();
    expect(isActive(tester, 'Giải trí'), isTrue);

    Rect chip(String label) => tester.getRect(find.widgetWithText(ChoiceChip, label));
    expect(chip('Giải trí').right, lessThanOrEqualTo(390)); // The row followed.

    position(tester).jumpTo(0);
    await tester.pumpAndSettle();
    expect(isActive(tester, 'Bản đồ'), isTrue);
    expect(chip('Bản đồ').left, greaterThanOrEqualTo(0));
  });

  testWidgets('large system text does not overflow', (tester) async {
    await pump(tester, text: 2);
    await tester.drag(page, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
