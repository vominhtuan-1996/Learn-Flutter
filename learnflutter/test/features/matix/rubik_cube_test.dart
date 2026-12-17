import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/matix/models/rubik_cube.dart';

void main() {
  test('one turn breaks the cube, four bring it back', () {
    final cube = RubikCube();
    expect(cube.isSolved, isTrue);
    const move = RubikMove(1, 1, 1);
    for (var i = 1; i <= 4; i++) {
      cube.apply(move);
      expect(cube.isSolved, i == 4, reason: 'after $i turns');
    }
    expect(cube.history, isEmpty);
  });

  test('turning all three layers together keeps it solved', () {
    final cube = RubikCube();
    for (final layer in const [-1, 0, 1]) {
      cube.apply(RubikMove(0, layer, 1));
    }
    expect(cube.isSolved, isTrue);
  });

  test('undoing the history solves any scramble', () {
    for (var seed = 0; seed < 20; seed++) {
      final cube = RubikCube();
      RubikCube.scramble(math.Random(seed)).forEach(cube.apply);
      expect(cube.isSolved, isFalse, reason: 'seed $seed');
      expect(cube.cubies.map((c) => c.position.toString()).toSet(), hasLength(27));
      for (final move in cube.history.reversed.toList()) {
        cube.apply(move.inverse);
      }
      expect(cube.isSolved, isTrue, reason: 'seed $seed');
    }
  });
}
