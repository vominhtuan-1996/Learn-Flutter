import 'dart:math';

/// Board state is `order`: `order[position] = pieceId`. Solved when every
/// piece sits at its own id. Pieces move by swapping, so every permutation
/// is solvable (unlike the sliding 15-puzzle).

bool isSolved(List<int> order) {
  for (var i = 0; i < order.length; i++) {
    if (order[i] != i) return false;
  }
  return true;
}

int correctCount(List<int> order) {
  var count = 0;
  for (var i = 0; i < order.length; i++) {
    if (order[i] == i) count++;
  }
  return count;
}

/// Random order of `count` pieces that is never already solved.
List<int> shuffledOrder(int count, Random random) {
  assert(count > 1);
  final order = List.generate(count, (i) => i);
  do {
    order.shuffle(random);
  } while (isSolved(order));
  return order;
}

/// One swap that puts a piece into its home: `(from, to)` positions,
/// or null when solved.
(int, int)? hintMove(List<int> order) {
  for (var home = 0; home < order.length; home++) {
    if (order[home] != home) return (order.indexOf(home), home);
  }
  return null;
}

List<int> swapPositions(List<int> order, int a, int b) {
  final next = List.of(order);
  next[a] = order[b];
  next[b] = order[a];
  return next;
}
