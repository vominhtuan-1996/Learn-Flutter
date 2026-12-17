import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

/// A quarter turn of the layer at [layer] (-1, 0 or 1) on [axis] (0 = x, 1 = y, 2 = z).
class RubikMove {
  const RubikMove(this.axis, this.layer, this.direction)
      : assert(direction == 1 || direction == -1);

  final int axis;
  final int layer;
  final int direction;

  RubikMove get inverse => RubikMove(axis, layer, -direction);

  bool undoes(RubikMove other) =>
      axis == other.axis && layer == other.layer && direction == -other.direction;

  Matrix4 rotation(double progress) =>
      Matrix4.identity()..rotate(axisVector(axis), direction * progress * math.pi / 2);

  static Vector3 axisVector(int axis) => Vector3.zero()..[axis] = 1;
}

/// One of the 27 blocks. [matrix] carries it from its solved place to its current one.
class Cubie {
  Cubie(this.home);

  final Vector3 home;
  Matrix4 matrix = Matrix4.identity();

  Vector3 get position => matrix.transformed3(home)..round();
}

class RubikCube {
  final List<Cubie> cubies = [
    for (var x = -1; x <= 1; x++)
      for (var y = -1; y <= 1; y++)
        for (var z = -1; z <= 1; z++) Cubie(Vector3(x * 1.0, y * 1.0, z * 1.0)),
  ];

  /// Moves that lead back to the solved cube when undone from last to first.
  final List<RubikMove> history = [];

  static final List<Vector3> directions = [
    for (var axis = 0; axis < 3; axis++)
      for (final sign in const [1.0, -1.0]) RubikMove.axisVector(axis) * sign,
  ];

  bool isInLayer(Cubie cubie, RubikMove move) => cubie.position[move.axis] == move.layer;

  /// Whether the face of [cubie] that looked towards [direction] when solved has a sticker.
  static bool hasSticker(Cubie cubie, Vector3 direction) => cubie.home.dot(direction) == 1;

  void apply(RubikMove move) {
    final rotation = move.rotation(1);
    for (final cubie in cubies.where((cubie) => isInLayer(cubie, move)).toList()) {
      cubie.matrix = rotation.multiplied(cubie.matrix);
      // Quarter turns only hold 0 and 1: rounding stops errors from piling up.
      for (var i = 0; i < 16; i++) {
        cubie.matrix.storage[i] = cubie.matrix.storage[i].roundToDouble();
      }
    }
    if (history.isNotEmpty && history.last.undoes(move)) {
      history.removeLast();
    } else {
      history.add(move);
    }
    if (isSolved) history.clear();
  }

  /// Solved when every side shows one color, however the whole cube is turned.
  bool get isSolved {
    final colorOfSide = <String, int>{};
    for (final cubie in cubies) {
      for (final (color, direction) in directions.indexed) {
        if (!hasSticker(cubie, direction)) continue;
        final side = (cubie.matrix.rotated3(direction)..round()).storage.map((v) => v.toInt());
        if (colorOfSide.putIfAbsent(side.join(','), () => color) != color) return false;
      }
    }
    return true;
  }

  static List<RubikMove> scramble(math.Random random, [int length = 20]) {
    final moves = <RubikMove>[];
    while (moves.length < length) {
      final move = RubikMove(random.nextInt(3), random.nextInt(3) - 1, random.nextBool() ? 1 : -1);
      if (moves.isEmpty || !moves.last.undoes(move)) moves.add(move);
    }
    return moves;
  }
}
