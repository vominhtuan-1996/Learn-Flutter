import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/component_demos/swipe_decision_screen.dart';

void main() {
  late List<String> items;
  late List<(String, bool)> results;

  Future<void> pump(WidgetTester tester) async {
    items = ['A', 'B', 'C'];
    results = [];
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: SizedBox(
            width: 300,
            height: 400,
            child: SwipeDeck<String>(
              items: items,
              onSwiped: (item, ok) => setState(() {
                items.remove(item);
                results.add((item, ok));
              }),
              cardBuilder: (_, s) => ColoredBox(color: Colors.blue, child: Center(child: Text('card $s'))),
            ),
          ),
        ),
      ),
    ));
  }

  testWidgets('quẹt phải quá ngưỡng thì duyệt, quẹt trái thì từ chối', (tester) async {
    await pump(tester);
    await tester.drag(find.text('card A'), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(results, [('A', true)]);

    await tester.drag(find.text('card B'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(results, [('A', true), ('B', false)]);
    expect(find.text('card C'), findsOneWidget);
  });

  testWidgets('kéo ít rồi thả chậm thì thẻ bật về, không quyết định', (tester) async {
    await pump(tester);
    final g = await tester.startGesture(tester.getCenter(find.text('card A')));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(4, 0));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 300)); // đứng yên trước khi thả: vận tốc ~0
    await g.up();
    await tester.pumpAndSettle();
    expect(results, isEmpty);
    expect(items.first, 'A');
  });
}
