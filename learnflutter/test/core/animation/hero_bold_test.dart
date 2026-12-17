import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_bold_screen.dart';

void main() {
  final decks = [
    Icons.bolt_rounded,
    Icons.water_drop_rounded,
    Icons.eco_rounded,
    Icons.favorite_rounded,
    Icons.star_rounded,
    Icons.diamond_rounded,
  ].map(find.byIcon).toList();

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HeroBoldScreen()));
  }

  Future<void> fly(WidgetTester tester) async {
    for (var i = 0; i < 64; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
  }

  Future<void> openAndClose(WidgetTester tester, Finder source, String detailTitle) async {
    await tester.tap(source, warnIfMissed: false);
    await fly(tester);
    expect(find.text(detailTitle), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await fly(tester);
    expect(find.text(detailTitle), findsNothing);
    expect(find.text('Hero táo bạo'), findsOneWidget);
  }

  testWidgets('shattered picture opens and closes', (tester) async {
    await start(tester);
    final picture =
        find.descendant(of: find.byType(Hero).first, matching: find.byType(CustomPaint));
    await openAndClose(tester, picture, 'Hoàng hôn trên núi');
  });

  testWidgets('bank card shows its front, then its back, then its front again', (tester) async {
    await start(tester);
    final front = find.text('LEARN FLUTTER');
    await tester.tap(front);
    await fly(tester);
    expect(front, findsNothing);
    expect(find.text('•••'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await fly(tester);
    expect(front, findsOneWidget);
  });

  testWidgets('cards leave one by one and all return to the deck', (tester) async {
    await start(tester);
    List<Offset> centers() => [for (final card in decks) tester.getCenter(card)];
    final fanned = centers();

    await tester.tap(decks.last);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    final early = centers();
    expect((early.first - fanned.first).distance, greaterThan(5));
    expect((early.last - fanned.last).distance, lessThan(1));

    await fly(tester);
    expect(find.text('Sáu chuyến bay'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await fly(tester);
    for (final (i, center) in centers().indexed) {
      expect((center - fanned[i]).distance, lessThan(0.5));
    }
  });

  testWidgets('jelly blob opens and closes', (tester) async {
    await start(tester);
    final blob = find.byIcon(Icons.bubble_chart_rounded);
    final rest = tester.getCenter(blob);
    await openAndClose(tester, blob, 'Từ giọt thành khung');
    expect(tester.getCenter(blob), rest);
  });
}
