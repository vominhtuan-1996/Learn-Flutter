import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_advanced_screen.dart';

void main() {
  Finder art(IconData icon) =>
      find.ancestor(of: find.byIcon(icon), matching: find.byType(ClipRRect)).first;

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HeroAdvancedScreen()));
  }

  /// Steps through a transition frame by frame so layout errors mid-flight surface.
  Future<void> fly(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Đóng'));
    await fly(tester);
  }

  testWidgets('title grows with the artwork and returns to its card', (tester) async {
    await start(tester);
    final title = find.text('Giai điệu đêm');
    final before = tester.getRect(title);
    await tester.tap(title);
    await tester.pump();
    var height = before.height;
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      final rect = tester.getRect(title);
      expect(rect.height, greaterThanOrEqualTo(height - 0.5)); // never shrinks on the way
      expect(rect.top, greaterThan(tester.getRect(art(Icons.music_note_rounded)).bottom));
      height = rect.height;
    }
    await fly(tester);
    expect(tester.getSize(title).height, greaterThan(before.height));
    await close(tester);
    expect(tester.getRect(title), rectMoreOrLessEquals(before, epsilon: 0.5));
  });

  testWidgets('a short drag springs back, a long drag flies home from the finger', (tester) async {
    await start(tester);
    final card = tester.getRect(art(Icons.swipe_rounded));
    await tester.tap(art(Icons.swipe_rounded));
    await fly(tester);
    final opened = tester.getRect(art(Icons.swipe_rounded));

    final short = await tester.startGesture(opened.center);
    await short.moveBy(const Offset(0, 60));
    await tester.pump(const Duration(milliseconds: 300));
    await short.moveBy(const Offset(0, 1));
    await tester.pump(const Duration(milliseconds: 300));
    await short.up();
    await fly(tester);
    expect(tester.getRect(art(Icons.swipe_rounded)), opened);

    final long = await tester.startGesture(opened.center);
    await long.moveBy(const Offset(30, 0));
    await long.moveBy(const Offset(0, 250));
    await tester.pump();
    final dragged = tester.getRect(art(Icons.swipe_rounded));
    await long.up();
    await tester.pump();
    await tester.pump();
    final takeoff = tester.getRect(art(Icons.swipe_rounded));
    expect((takeoff.center - dragged.center).distance, lessThan(5));
    await fly(tester);
    expect(tester.getRect(art(Icons.swipe_rounded)), card);
    expect(find.text('Hero nâng cao'), findsOneWidget);
  });

  testWidgets('after swiping, the viewed photo lands on its own thumbnail', (tester) async {
    await start(tester);
    final thumb = tester.getRect(art(Icons.water_rounded));
    await tester.tap(art(Icons.wb_sunny_rounded));
    await fly(tester);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.text('2 / 6'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(art(Icons.water_rounded)).width, greaterThan(thumb.width));
    await fly(tester);
    expect(tester.getRect(art(Icons.water_rounded)), thumb);
    expect(art(Icons.wb_sunny_rounded).hitTestable(), findsOneWidget);
  });

  testWidgets('card expands to a full page and collapses back', (tester) async {
    await start(tester);
    final card = tester.getRect(art(Icons.flight_takeoff_rounded));
    await tester.tap(find.text('Đà Lạt 3 ngày 2 đêm'));
    await fly(tester);
    expect(find.text('Ngày 3'), findsOneWidget);
    await close(tester);
    expect(find.text('Ngày 3'), findsNothing);
    expect(tester.getRect(art(Icons.flight_takeoff_rounded)), card);
  });
}
