import 'cube.dart';

/// Một giai đoạn của phương pháp giải theo tầng.
class SolveStage {
  const SolveStage(this.title, this.hint, this.moves);
  final String title;
  final String hint;
  final List<Move> moves;
}

/// Giải theo tầng (beginner): tầng 1 ở mặt D, tầng cuối ở mặt U — không cần lật khối.
///
/// Mỗi bước dùng các công thức kinh điển; chỗ nào có nhiều trường hợp thì thử các biến thể
/// trên bản sao khối và chọn cái đạt mục tiêu, nên không phải chép tay từng ca.
List<SolveStage> solveLayerByLayer(Cube input) {
  final s = _Solver(input.copy());
  final stages = [
    SolveStage('Dấu cộng mặt dưới', 'Đưa 4 cạnh của mặt D về đúng chỗ, khớp màu với tâm hai bên.', s.cross()),
    SolveStage('Góc tầng 1', 'Lặp R U R\' U\' tại từng góc cho đến khi góc vào đúng vị trí.', s.firstLayerCorners()),
    SolveStage('Cạnh tầng giữa', 'Chèn 4 cạnh tầng giữa từ tầng trên xuống trái hoặc phải.', s.middleEdges()),
    SolveStage('Dấu cộng mặt trên', 'F R U R\' U\' F\' cho tới khi mặt U có dấu cộng.', s.lastLayerCross()),
    SolveStage('Cạnh tầng trên', 'Sune (R U R\' U R U2 R\') để xếp 4 cạnh mặt U đúng màu bên.', s.lastLayerEdges()),
    SolveStage(
        'Vị trí góc tầng trên', 'U R U\' L\' U R\' U\' L để đưa 4 góc về đúng chỗ.', s.lastLayerCornerPositions()),
    SolveStage('Xoay góc tầng trên', 'Lặp R\' D\' R D ở góc phải-trước, xoay U để chuyển góc.',
        s.lastLayerCornerOrientation()),
  ];
  if (!s.cube.isSolved) throw StateError('Không giải được — trạng thái khối không hợp lệ');
  return [
    for (final st in stages)
      if (st.moves.isNotEmpty) SolveStage(st.title, st.hint, simplify(st.moves)),
  ];
}

/// Gộp nước liên tiếp cùng mặt (U U -> U2, U U' -> bỏ).
List<Move> simplify(List<Move> moves) {
  final out = <Move>[];
  for (final m in moves) {
    if (out.isNotEmpty && out.last.face == m.face) {
      final t = (out.removeLast().turns + m.turns) % 4;
      if (t != 0) out.add(Move(m.face, t));
    } else {
      out.add(m);
    }
  }
  return out;
}

const _sides = [Face.F, Face.R, Face.B, Face.L];

/// Đổi tên mặt như khi xoay cả khối quanh trục dọc k lần: công thức viết cho "trước = F, phải = R"
/// thành công thức cho "trước = sides[k]".
List<Move> _relabel(List<Move> alg, int k) => [
      for (final m in alg) _sides.contains(m.face) ? Move(_sides[(_sides.indexOf(m.face) + k) % 4], m.turns) : m,
    ];

final _sexy = parseMoves("R U R' U'");
final _popEdge = parseMoves("R U R'");
final _rightInsert = parseMoves("U R U' R' U' F' U F");
final _leftInsert = parseMoves("U' L' U L U F U' F'");
final _flipCross = parseMoves("F R U R' U' F'");
final _sune = parseMoves("R U R' U R U2 R'");
final _niklas = parseMoves("U R U' L' U R' U' L");
final _twist = parseMoves("R' D' R D");
final _allMoves = [
  for (final f in Face.values)
    for (var t = 1; t <= 3; t++) Move(f, t)
];
List<Move> _u(int j) => j % 4 == 0 ? [] : [Move(Face.U, j % 4)];

// Chỉ số trong edgeFacelets / cornerFacelets.
const _crossTargets = [5, 4, 7, 6]; // DF DR DB DL  (k = 0..3)
const _crossAbove = [1, 0, 3, 2]; // UF UR UB UL
const _cornerTargets = [4, 7, 6, 5]; // DFR DRB DBL DLF
const _cornerAbove = [0, 3, 2, 1]; // URF UBR ULB UFL
const _middleTargets = [8, 11, 10, 9]; // FR BR BL FL
const _edgeDownFace = {4: Face.R, 5: Face.F, 6: Face.L, 7: Face.B};

class _Solver {
  _Solver(this.cube);
  final Cube cube;

  bool _edgeOk(Cube c, int pos) => edgeFacelets[pos].every((i) => c.f[i] == i ~/ 9);
  bool _cornerOk(Cube c, int pos) => cornerFacelets[pos].every((i) => c.f[i] == i ~/ 9);

  int _findEdge(Set<int> colors) =>
      List.generate(12, (p) => p).firstWhere((p) => edgeFacelets[p].map((i) => cube.f[i]).toSet().containsAll(colors));

  int _findCorner(Set<int> colors) =>
      List.generate(8, (p) => p).firstWhere((p) => cornerFacelets[p].map((i) => cube.f[i]).toSet().containsAll(colors));

  List<Move> _do(List<Move> moves, List<Move> log) {
    cube.applyAll(moves);
    log.addAll(moves);
    return moves;
  }

  /// Tìm chuỗi ngắn nhất (≤ maxDepth) đạt [goal] — chỉ dùng cho bước cuối của mỗi cạnh dấu cộng.
  List<Move>? _search(bool Function(Cube) goal, int maxDepth) {
    final path = <Move>[];
    bool dfs(int depth) {
      if (goal(cube)) return true;
      if (depth == 0) return false;
      for (final m in _allMoves) {
        if (path.isNotEmpty && path.last.face == m.face) continue;
        cube.apply(m);
        path.add(m);
        if (dfs(depth - 1)) return true;
        path.removeLast();
        cube.apply(m.inverse);
      }
      return false;
    }

    for (var d = 0; d <= maxDepth; d++) {
      if (dfs(d)) return path;
    }
    return null;
  }

  /// Thử lần lượt các chuỗi ứng viên trên bản sao, trả chuỗi đầu tiên đạt mục tiêu.
  List<Move> _firstThat(Iterable<List<Move>> candidates, bool Function(Cube) goal, String stage) {
    for (final cand in candidates) {
      final c = cube.copy()..applyAll(cand);
      if (goal(c)) return cand;
    }
    throw StateError('Bước "$stage" không tìm được lời giải');
  }

  bool _crossDone(Cube c, int upTo) => [for (var k = 0; k <= upTo; k++) _crossTargets[k]].every((p) => _edgeOk(c, p));
  bool _f1Done(Cube c, int upTo) =>
      _crossDone(c, 3) && [for (var k = 0; k <= upTo; k++) _cornerTargets[k]].every((p) => _cornerOk(c, p));
  bool _f2lDone(Cube c, int upTo) =>
      _f1Done(c, 3) && [for (var k = 0; k <= upTo; k++) _middleTargets[k]].every((p) => _edgeOk(c, p));

  List<Move> cross() {
    final log = <Move>[];
    for (var k = 0; k < 4; k++) {
      final target = _crossTargets[k];
      if (_edgeOk(cube, target)) continue;
      final colors = edgeColors[target].toSet();
      var pos = _findEdge(colors);
      if (_edgeDownFace.containsKey(pos)) _do([Move(_edgeDownFace[pos]!, 2)], log);
      pos = _findEdge(colors);
      if (pos >= 8) _do(_relabel(_popEdge, _middleTargets.indexOf(pos)), log);
      for (var j = 0; j < 4 && _findEdge(colors) != _crossAbove[k]; j++) {
        _do(_u(1), log);
      }
      final finish = _search((c) => _crossDone(c, k), 4) ?? (throw StateError('Không đặt được cạnh dấu cộng'));
      log.addAll(finish); // _search đã áp nước lên khối
    }
    return log;
  }

  List<Move> firstLayerCorners() {
    final log = <Move>[];
    for (var k = 0; k < 4; k++) {
      final target = _cornerTargets[k];
      if (_cornerOk(cube, target)) continue;
      final colors = cornerColors[target].toSet();
      final pos = _findCorner(colors);
      if (pos >= 4) _do(_relabel(_sexy, _cornerTargets.indexOf(pos)), log); // đẩy góc lên tầng trên
      for (var j = 0; j < 4 && _findCorner(colors) != _cornerAbove[k]; j++) {
        _do(_u(1), log);
      }
      for (var i = 0; i < 6 && !_cornerOk(cube, target); i++) {
        _do(_relabel(_sexy, k), log);
      }
    }
    return log;
  }

  List<Move> middleEdges() {
    final log = <Move>[];
    for (var k = 0; k < 4; k++) {
      final target = _middleTargets[k];
      if (_edgeOk(cube, target)) continue;
      final pos = _findEdge(edgeColors[target].toSet());
      if (pos >= 8) _do(_relabel(_rightInsert, _middleTargets.indexOf(pos)), log); // đẩy cạnh lên tầng trên
      _do(
        _firstThat([
          for (var j = 0; j < 4; j++) ...[
            [..._u(j), ..._relabel(_rightInsert, k)],
            [..._u(j), ..._relabel(_leftInsert, (k + 1) % 4)],
          ],
        ], (c) => _f2lDone(c, k), 'tầng giữa'),
        log,
      );
    }
    return log;
  }

  List<Move> lastLayerCross() {
    final log = <Move>[];
    bool done(Cube c) => _f2lDone(c, 3) && [1, 3, 5, 7].every((i) => c.f[i] == Face.U.index);
    if (done(cube)) return log;
    _do(
        _firstThat(
            _tokens([
              for (var j = 0; j < 4; j++) [..._u(j), ..._flipCross]
            ], 3),
            done,
            'dấu cộng mặt trên'),
        log);
    return log;
  }

  List<Move> lastLayerEdges() {
    final log = <Move>[];
    bool done(Cube c) => _f2lDone(c, 3) && [0, 1, 2, 3].every((p) => _edgeOk(c, p));
    if (done(cube)) return log;
    final seqs = [
      for (final t in _tokens([
        for (var j = 0; j < 4; j++) [..._u(j), ..._sune]
      ], 3))
        for (var j = 0; j < 4; j++) [...t, ..._u(j)],
    ];
    _do(_firstThat(seqs, done, 'cạnh tầng trên'), log);
    return log;
  }

  List<Move> lastLayerCornerPositions() {
    final log = <Move>[];
    bool placed(Cube c, int p) => cornerFacelets[p].map((i) => c.f[i]).toSet().containsAll(cornerColors[p]);
    bool done(Cube c) => _f2lDone(c, 3) && [0, 1, 2, 3].every((p) => _edgeOk(c, p) && placed(c, p));
    if (done(cube)) return log;
    _do(_firstThat(_tokens([for (var k = 0; k < 4; k++) _relabel(_niklas, k)], 3), done, 'vị trí góc'), log);
    return log;
  }

  List<Move> lastLayerCornerOrientation() {
    final log = <Move>[];
    if (cube.isSolved) return log;
    for (var corner = 0; corner < 4; corner++) {
      for (var i = 0; i < 6 && cube.f[8] != Face.U.index; i++) {
        _do(_twist, log);
      }
      _do(_u(1), log);
    }
    for (var j = 0; j < 4 && !cube.isSolved; j++) {
      _do(_u(1), log);
    }
    return log;
  }

  /// Mọi chuỗi ghép từ 0..maxLen "token", ngắn trước.
  Iterable<List<Move>> _tokens(List<List<Move>> tokens, int maxLen) sync* {
    var level = <List<Move>>[[]];
    for (var len = 0; len <= maxLen; len++) {
      yield* level;
      level = [
        for (final s in level)
          for (final t in tokens) [...s, ...t]
      ];
    }
  }
}
