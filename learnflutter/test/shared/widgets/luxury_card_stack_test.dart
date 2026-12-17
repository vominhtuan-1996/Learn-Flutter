import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/component_demos/luxury_card_stack_test_screen.dart';
import 'package:learnflutter/shared/widgets/display/luxury_card_stack/luxury_card_stack.dart';

void main() {
  final swiped = <int>[];
  setUp(swiped.clear);

  // const on purpose: the deck must not reorder the caller's list.
  const items = ['A', 'B', 'C', 'D'];

  Future<void> pump(WidgetTester tester, {List<String> cards = items, ValueChanged<int>? onTap}) =>
      tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: LuxuryCardStackView(
              items: cards,
              cardSize: const Size(300, 200),
              onSwipeEnd: swiped.add,
              onCardTap: onTap,
              cardBuilder: (_, item, index) => ColoredBox(
                color: Colors.primaries[index],
                child: Text('$item$index'),
              ),
            ),
          ),
        ),
      ));

  /// Painted last, so it is the one on top.
  String topCard(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(of: find.byType(LuxuryCardStackView<String>), matching: find.byType(Text)),
      )
      .last
      .data!;

  final deck = find.byType(LuxuryCardStackView<String>);

  testWidgets('a throw in any direction sends the top card to the back', (tester) async {
    await pump(tester);
    expect(topCard(tester), 'A0');
    for (final throwBy in const [
      Offset(160, 0),
      Offset(-160, 0),
      Offset(0, 160),
      Offset(0, -160)
    ]) {
      await tester.drag(deck, throwBy);
      await tester.pumpAndSettle();
    }
    expect(swiped, [0, 1, 2, 3]);
    expect(topCard(tester), 'A0'); // Back to the start, still with its own index.
  });

  testWidgets('a short drag springs back without jumping', (tester) async {
    await pump(tester);
    final rest = tester.getCenter(find.text('A0'));
    final gesture = await tester.startGesture(tester.getCenter(deck));
    await gesture.moveBy(const Offset(0, 40));
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.moveBy(const Offset(0, 1));
    final held = (tester.getCenter(find.text('A0')) - rest).distance;
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.up();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect((tester.getCenter(find.text('A0')) - rest).distance, lessThan(held + 5));
    }
    await tester.pumpAndSettle();
    expect((tester.getCenter(find.text('A0')) - rest).distance, lessThan(0.5));
    expect(swiped, isEmpty);
  });

  testWidgets('no card jumps at any moment of a throw', (tester) async {
    await pump(tester);
    await tester.drag(deck, const Offset(130, 0));
    await tester.pump(); // Lays out the dragged position before the first reading.
    Map<String, Offset> positions() => {
          for (final name in ['A0', 'B1', 'C2'])
            if (tester.any(find.text(name))) name: tester.getTopLeft(find.text(name)),
        };
    var before = positions();
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 12));
      final now = positions();
      for (final name in now.keys.where(before.containsKey)) {
        expect((now[name]! - before[name]!).distance, lessThan(45), reason: '$name, frame $i');
      }
      before = now;
    }
  });

  testWidgets('next and previous undo each other', (tester) async {
    final controller = LuxuryCardStackController(vsync: tester);
    await tester.pumpWidget(MaterialApp(
      home: LuxuryCardStackView(
        items: items,
        controller: controller,
        cardBuilder: (_, item, index) => Text('$item$index'),
      ),
    ));
    controller.next();
    await tester.pumpAndSettle();
    expect(topCard(tester), 'B1');
    controller.previous();
    await tester.pumpAndSettle();
    controller.previous();
    await tester.pumpAndSettle();
    expect(topCard(tester), 'D3');
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('handles one card, no cards and leaving mid-throw', (tester) async {
    await pump(tester, cards: const []);
    await pump(tester, cards: const ['Only']);
    await tester.drag(deck, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(topCard(tester), 'Only0');
    expect(swiped, isEmpty);

    await pump(tester);
    await tester.drag(deck, const Offset(200, 0));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(swiped, isEmpty);
  });

  testWidgets('demo: the Hero returns to the card last viewed', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LuxuryCardStackTestScreen()));
    await tester.tap(find.text('Aurora'));
    for (var i = 0; i < 35; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('(1/5)'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.textContaining('(2/5)'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sunset'));
    await tester.pumpAndSettle();
    expect(find.textContaining('(2/5)'), findsOneWidget);
  });
}
