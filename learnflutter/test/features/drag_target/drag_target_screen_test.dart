import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/drag_target/drag_target_screen.dart';

void main() {
  group('reorderItems', () {
    test('swap exchanges the two positions', () {
      expect(reorderItems([1, 2, 3, 4], 0, 2, DropMode.swap), [3, 2, 1, 4]);
    });

    test('insert moves forward and shifts the rest back', () {
      expect(reorderItems([1, 2, 3, 4], 0, 2, DropMode.insert), [2, 3, 1, 4]);
    });

    test('insert moves backward and shifts the rest forward', () {
      expect(reorderItems([1, 2, 3, 4], 3, 1, DropMode.insert), [1, 4, 2, 3]);
    });

    test('same index returns an equal copy, not the input', () {
      final input = [1, 2];
      final out = reorderItems(input, 1, 1, DropMode.swap);
      expect(out, input);
      expect(identical(out, input), isFalse);
    });
  });

  group('DragTargetScreen', () {
    Future<DragTargetScreenState> pumpScreen(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: DragTargetScreen()));
      return tester.state(find.byType(DragTargetScreen));
    }

    Future<void> drag(
        WidgetTester tester, Finder from, Finder Function() to) async {
      final gesture = await tester.startGesture(tester.getCenter(from));
      await gesture.moveBy(const Offset(20, 20));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.moveTo(tester.getCenter(to()));
      await tester.pump();
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('should swap tiles when one is dropped on another',
        (tester) async {
      final state = await pumpScreen(tester);
      final before = List.of(state.tiles);

      await drag(tester, find.byKey(const ValueKey('tile-0')),
          () => find.byKey(const ValueKey('tile-2')));

      expect(state.tiles[0], before[2]);
      expect(state.tiles[2], before[0]);
      expect(state.tiles.length, before.length);
    });

    testWidgets(
        'should keep a placeholder so the row does not collapse while dragging',
        (tester) async {
      await pumpScreen(tester);
      final tile2 = tester.getCenter(find.byKey(const ValueKey('tile-2')));

      final gesture = await tester
          .startGesture(tester.getCenter(find.byKey(const ValueKey('tile-0'))));
      await gesture.moveBy(const Offset(20, 20));
      await tester.pump();

      expect(find.byKey(const ValueKey('placeholder-0')), findsOneWidget);
      expect(tester.getCenter(find.byKey(const ValueKey('tile-2'))), tile2);
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('should delete a tile dropped on the trash and undo it',
        (tester) async {
      final state = await pumpScreen(tester);
      final before = List.of(state.tiles);

      await drag(tester, find.byKey(const ValueKey('tile-1')),
          () => find.byKey(const ValueKey('trash')));
      expect(state.tiles.length, before.length - 1);
      expect(state.tiles.contains(before[1]), isFalse);

      await tester.tap(find.byTooltip('Hoàn tác'));
      await tester.pump();
      expect(state.tiles, before);
    });

    testWidgets('should reject produce dropped in the wrong bucket',
        (tester) async {
      await pumpScreen(tester);
      final apple = find.byKey(const ValueKey('produce-🍎'));

      await drag(
          tester, apple, () => find.byKey(const ValueKey('bucket-Rau củ')));
      expect(find.text('Rau củ (0)'), findsOneWidget);
      expect(apple, findsOneWidget);

      await drag(
          tester, apple, () => find.byKey(const ValueKey('bucket-Trái cây')));
      expect(find.text('Trái cây (1)'), findsOneWidget);
      expect(apple, findsNothing);
    });
  });
}
