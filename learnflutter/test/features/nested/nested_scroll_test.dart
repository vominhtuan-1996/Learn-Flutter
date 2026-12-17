import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/nested/nested_scroll_kind.dart';
import 'package:learnflutter/features/nested/nested_scroll_screen.dart';
import 'package:learnflutter/features/nested/widgets/header_visuals.dart';
import 'package:learnflutter/features/nested/widgets/linked_scrolls.dart';
import 'package:learnflutter/features/nested/widgets/nested_header_view.dart';

void main() {
  const both = TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android});

  Future<void> open(WidgetTester tester, Widget page, [Size size = const Size(390, 844)]) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
    await tester.pumpAndSettle();
  }

  for (final kind in NestedScrollKind.values) {
    testWidgets('${kind.name} survives being scrolled around', (tester) async {
      for (final size in const [Size(390, 844), Size(320, 568), Size(844, 390)]) {
        await open(tester, kind.page, size);
        final center = size.center(const Offset(0, 60));
        for (final dy in [-120.0, 250.0, -300.0, -300.0, 200.0, 300.0, 300.0]) {
          final gesture = await tester.startGesture(center);
          for (var i = 0; i < 10; i++) {
            await gesture.moveBy(Offset(0, dy / 10));
            await tester.pump(const Duration(milliseconds: 16));
            expect(tester.takeException(), isNull, reason: '$size $dy');
          }
          await gesture.up();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$size $dy');
        }
      }
    }, variant: both);
  }

  testWidgets('the header closes first, stays, and grows when pulled', (tester) async {
    late HeaderFrame frame;
    await open(
      tester,
      NestedHeaderView(
        builder: (latest) {
          frame = latest;
          return const SizedBox();
        },
      ),
    );
    expect((frame.collapse, frame.pull, frame.top), (0, 0, 47));
    final openHeight = frame.size.height;
    final firstRow = tester.getTopLeft(find.text('Mới nhất 1')).dy;

    final gesture = await tester.startGesture(const Offset(195, 600));
    await gesture.moveBy(const Offset(0, 40));
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();
    expect(frame.pull, greaterThan(20));
    expect(frame.size.height, closeTo(openHeight + frame.pull, 0.1));
    // The list moves along, so there is no gap and no overlap.
    expect(tester.getTopLeft(find.text('Mới nhất 1')).dy, closeTo(firstRow + frame.pull, 0.1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(frame.pull, 0);

    await tester.drag(find.byType(TabBarView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(frame.collapse, 1);
    expect(frame.size.height, 47 + HeaderFrame.toolbarHeight);
  }, variant: both);

  testWidgets('each tab remembers its position', (tester) async {
    await open(tester, NestedScrollKind.tabs.page);
    await tester.drag(find.byType(TabBarView), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Nhạc 1'), findsNothing);
    await tester.tap(find.text('Sách'));
    await tester.pumpAndSettle();
    expect(find.text('Sách 1'), findsOneWidget);
    await tester.tap(find.text('Nhạc'));
    await tester.pumpAndSettle();
    expect(find.text('Nhạc 1'), findsNothing);
  });

  testWidgets('one drag runs from the list into the next page and back', (tester) async {
    await open(tester, const HandoverDemo());
    ScrollPosition list() => tester
        .state<ScrollableState>(
          find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)),
        )
        .position;
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;

    final gesture = await tester.startGesture(const Offset(195, 700));
    await gesture.moveBy(const Offset(0, -30)); // Wins the gesture.
    while (list().extentAfter > 0) {
      await gesture.moveBy(const Offset(0, -50));
      await tester.pump();
      if (list().extentAfter > 0) expect(pages.offset, 0);
    }
    // Only known now: until the last row is built, the length is an estimate.
    final end = list().pixels;
    expect(end, greaterThan(300));
    for (var i = 0; i < 3; i++) {
      await gesture.moveBy(const Offset(0, -50));
      await tester.pump();
    }
    expect(pages.offset, greaterThan(100));
    expect(list().pixels, end);

    // Going back closes the page first, and then scrolls the list with what is left.
    await gesture.moveBy(Offset(0, pages.offset + 30));
    await tester.pump();
    expect(pages.offset, closeTo(0, 0.5));
    expect(list().pixels, closeTo(end - 30, 0.5));

    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(const Offset(0, -50));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(pages.page, 1);
    expect(find.textContaining('Chương 2'), findsOneWidget);
  }, variant: both);

  testWidgets('the columns move opposite ways from either side', (tester) async {
    await open(tester, const OppositeColumnsDemo());
    for (final (x, dy) in const [(100.0, -200.0), (300.0, 150.0), (300.0, 150.0)]) {
      await tester.dragFrom(Offset(x, 500), Offset(0, dy));
      await tester.pumpAndSettle();
      final offsets = [
        for (final state in tester.stateList<ScrollableState>(find.byType(Scrollable)))
          state.position.pixels,
      ];
      expect(offsets[0], greaterThan(0));
      expect(offsets[0], closeTo(offsets[1], 0.01));
    }
  });

  testWidgets('table headers follow their cells', (tester) async {
    await open(tester, const FrozenTableDemo());
    final name = tester.getTopLeft(find.text('Số 3'));
    final month = tester.getTopLeft(find.text('Tháng 3'));
    await tester.dragFrom(const Offset(300, 500), const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Số 3')), name);
    expect(tester.getTopLeft(find.text('Tháng 3')).dx, lessThan(month.dx - 100));
    await tester.dragFrom(const Offset(250, 600), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Tháng 3')).dy, month.dy);
    expect(find.text('Cửa hàng').hitTestable(), findsOneWidget);
  });

  test('folded strips fill exactly the space there is', () {
    expect(foldAngle(50, 50), closeTo(0, 0.001));
    expect(foldAngle(50, 0), closeTo(1.5708, 0.001));
    expect(foldAngle(50, 20), greaterThan(foldAngle(50, 30)));
  });

  testWidgets('the menu lists and opens every demo, with a way back', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NestedScrollScreen()));
    for (final kind in NestedScrollKind.values) {
      final tile = find.widgetWithText(ListTile, kind.title);
      await tester.scrollUntilVisible(tile, 120);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byWidget(kind.page), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });
}
