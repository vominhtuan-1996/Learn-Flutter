import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnflutter/features/setting/cubit/setting_cubit.dart';
import 'package:learnflutter/features/tile_puzzle/tile_puzzle_logic.dart';
import 'package:learnflutter/features/tile_puzzle/tile_puzzle_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('tile puzzle logic', () {
    test('shuffledOrder is a permutation that is never solved', () {
      final random = Random(1);
      for (var i = 0; i < 200; i++) {
        final order = shuffledOrder(4, random);
        expect(order.toSet(), {0, 1, 2, 3});
        expect(isSolved(order), isFalse);
      }
    });

    test('hintMove puts the first misplaced piece home', () {
      final order = [2, 1, 0, 3];
      final (from, to) = hintMove(order)!;
      final next = swapPositions(order, from, to);
      expect(next, [0, 1, 2, 3]);
      expect(hintMove(next), isNull);
    });

    test('correctCount counts pieces at their home', () {
      expect(correctCount([0, 2, 1, 3]), 2);
      expect(correctCount([]), 0);
    });

    test('repeated hints solve any board in at most n-1 swaps', () {
      var order = shuffledOrder(25, Random(9));
      var swaps = 0;
      for ((int, int)? m = hintMove(order); m != null; m = hintMove(order)) {
        order = swapPositions(order, m.$1, m.$2);
        swaps++;
      }
      expect(isSolved(order), isTrue);
      expect(swaps, lessThanOrEqualTo(24));
    });
  });

  group('TilePuzzleScreen', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      GoogleFonts.config.allowRuntimeFetching = false;
    });

    Future<TilePuzzleScreenState> pumpGame(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(BlocProvider(
        create: (_) => SettingThemeCubit(),
        child: MaterialApp(home: TilePuzzleScreen(random: Random(4))),
      ));
      await tester.pump();
      return tester.state(find.byType(TilePuzzleScreen));
    }

    testWidgets('should swap two cells when one is dropped on another',
        (tester) async {
      final state = await pumpGame(tester);
      // Pick two misplaced positions so the lock option does not block them.
      final misplaced = [
        for (var p = 0; p < state.order.length; p++)
          if (state.order[p] != p) p
      ];
      final a = misplaced[0], b = misplaced[1];
      final before = List.of(state.order);

      final gesture = await tester
          .startGesture(tester.getCenter(find.byKey(ValueKey('cell-$a'))));
      await gesture.moveBy(const Offset(15, 15));
      await tester.pump();
      await gesture.moveTo(tester.getCenter(find.byKey(ValueKey('cell-$b'))));
      await tester.pump();
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.order[a], before[b]);
      expect(state.order[b], before[a]);
      expect(find.text('1'), findsWidgets); // move counter
    });

    testWidgets('should solve with hints and show the win dialog',
        (tester) async {
      final state = await pumpGame(tester);
      while (!isSolved(state.order)) {
        await tester.tap(find.byTooltip('Gợi ý'));
        await tester.pump();
      }
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('Kỷ lục mới! 🏆'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('tile_puzzle_best_3'), isNotNull);

      await tester.tap(find.text('Chơi lại'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(isSolved(state.order), isFalse);
    });
  });
}
