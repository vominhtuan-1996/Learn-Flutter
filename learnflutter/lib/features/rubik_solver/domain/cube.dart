/// Khối Rubik 3×3 dạng 54 facelet, thứ tự chuẩn Kociemba: U R F D L B, mỗi mặt 9 ô
/// theo hàng (trái→phải, trên→dưới) khi nhìn thẳng vào mặt đó:
/// - U nhìn từ trên, cạnh B ở phía trên ảnh; D nhìn từ dưới, cạnh F ở phía trên ảnh.
/// - R, F, L, B: U ở phía trên ảnh.
/// Giá trị mỗi ô là chỉ số mặt (0..5) mà màu đó thuộc về (xác định bởi ô tâm).
library;

enum Face { U, R, F, D, L, B }

/// Toạ độ: x sang phải (R), y lên trên (U), z ra phía trước (F).
class _Vec {
  const _Vec(this.x, this.y, this.z);
  final int x, y, z;

  int axis(int a) => a == 0 ? x : (a == 1 ? y : z);

  /// Quay 90° theo chiều kim đồng hồ khi nhìn từ phía dương của trục [a] ([times] lần).
  _Vec rot(int a, int times) {
    var v = this;
    for (var i = 0; i < times % 4; i++) {
      v = switch (a) {
        0 => _Vec(v.x, v.z, -v.y),
        1 => _Vec(-v.z, v.y, v.x),
        _ => _Vec(v.y, -v.x, v.z),
      };
    }
    return v;
  }

  @override
  String toString() => '$x,$y,$z';
}

class _Sticker {
  const _Sticker(this.pos, this.normal);
  final _Vec pos;
  final _Vec normal;
}

_Sticker _stickerOf(int index) {
  final f = Face.values[index ~/ 9];
  final r = index % 9 ~/ 3, c = index % 3;
  return switch (f) {
    Face.U => _Sticker(_Vec(c - 1, 1, r - 1), const _Vec(0, 1, 0)),
    Face.R => _Sticker(_Vec(1, 1 - r, 1 - c), const _Vec(1, 0, 0)),
    Face.F => _Sticker(_Vec(c - 1, 1 - r, 1), const _Vec(0, 0, 1)),
    Face.D => _Sticker(_Vec(c - 1, -1, 1 - r), const _Vec(0, -1, 0)),
    Face.L => _Sticker(_Vec(-1, 1 - r, c - 1), const _Vec(-1, 0, 0)),
    Face.B => _Sticker(_Vec(1 - c, 1 - r, -1), const _Vec(0, 0, -1)),
  };
}

final _stickers = List.generate(54, _stickerOf);
final _indexOf = {for (var i = 0; i < 54; i++) '${_stickers[i].pos}|${_stickers[i].normal}': i};

/// Trục và hướng của từng mặt: (trục, dấu).
const _faceAxis = {
  Face.U: (1, 1),
  Face.D: (1, -1),
  Face.R: (0, 1),
  Face.L: (0, -1),
  Face.F: (2, 1),
  Face.B: (2, -1),
};

/// Hoán vị cho một lượt xoay mặt 90° thuận chiều kim đồng hồ (nhìn từ ngoài vào mặt đó).
/// Sinh từ hình học nên không phải chép tay các chu trình.
List<int> _quarterTurn(Face face) {
  final (axis, sign) = _faceAxis[face]!;
  // Mặt âm (L, D, B): thuận chiều khi nhìn từ phía âm = ngược chiều khi nhìn từ phía dương.
  final times = sign > 0 ? 1 : 3;
  final perm = List.generate(54, (i) => i); // perm[đích] = nguồn
  for (var i = 0; i < 54; i++) {
    final s = _stickers[i];
    if (s.pos.axis(axis) != sign) continue;
    final p = s.pos.rot(axis, times), n = s.normal.rot(axis, times);
    perm[_indexOf['$p|$n']!] = i;
  }
  return perm;
}

final _turns = {for (final f in Face.values) f: _quarterTurn(f)};

/// Một nước đi: mặt + số lần quay 90° thuận chiều (1 = X, 2 = X2, 3 = X').
class Move {
  const Move(this.face, this.turns);
  final Face face;
  final int turns;

  static Move parse(String s) {
    final face = Face.values.byName(s[0]);
    final suffix = s.substring(1);
    return Move(face, suffix == "'" ? 3 : (suffix == '2' ? 2 : 1));
  }

  Move get inverse => Move(face, 4 - turns);

  @override
  String toString() => '${face.name}${turns == 1 ? '' : (turns == 2 ? '2' : "'")}';

  @override
  bool operator ==(Object other) => other is Move && other.face == face && other.turns == turns;

  @override
  int get hashCode => Object.hash(face, turns);
}

List<Move> parseMoves(String s) => s.trim().isEmpty ? [] : s.trim().split(RegExp(r'\s+')).map(Move.parse).toList();

class Cube {
  Cube(List<int> facelets) : f = List.of(facelets) {
    if (f.length != 54) throw ArgumentError('Cần đúng 54 ô, nhận ${f.length}');
  }

  Cube.solved() : f = List.generate(54, (i) => i ~/ 9);

  final List<int> f;

  Cube copy() => Cube(f);

  bool get isSolved {
    for (var i = 0; i < 54; i++) {
      if (f[i] != i ~/ 9) return false;
    }
    return true;
  }

  void apply(Move m) {
    final p = _turns[m.face]!;
    for (var t = 0; t < m.turns; t++) {
      final old = List.of(f);
      for (var i = 0; i < 54; i++) {
        f[i] = old[p[i]];
      }
    }
  }

  void applyAll(Iterable<Move> moves) => moves.forEach(apply);

  /// Ghép 6 ma trận 3×3 (theo thứ tự U R F D L B) thành khối.
  /// Giá trị trong ma trận là mã màu bất kỳ; mã của ô tâm mỗi mặt quyết định mặt đó.
  static Cube fromFaces(List<List<int>> faces) {
    if (faces.length != 6 || faces.any((m) => m.length != 9)) {
      throw ArgumentError('Cần 6 mặt, mỗi mặt 9 ô');
    }
    final centerToFace = {for (var i = 0; i < 6; i++) faces[i][4]: i};
    if (centerToFace.length != 6) throw ArgumentError('6 ô tâm phải có 6 màu khác nhau');
    return Cube([
      for (final m in faces)
        for (final c in m) centerToFace[c] ?? (throw ArgumentError('Màu $c không trùng ô tâm nào')),
    ]);
  }

  @override
  String toString() => f.map((i) => Face.values[i].name).join();
}

/// Xoay ma trận 3×3 (danh sách 9 phần tử) 90° thuận chiều [times] lần — dùng khi mặt bị chụp lệch.
List<T> rot90<T>(List<T> m, [int times = 1]) {
  var r = m;
  for (var t = 0; t < times % 4; t++) {
    r = [
      for (var row = 0; row < 3; row++)
        for (var col = 0; col < 3; col++) r[(2 - col) * 3 + row]
    ];
  }
  return r;
}

/// Vị trí facelet của 12 cạnh và 8 góc (chuẩn Kociemba).
const edgeFacelets = [
  [5, 10], [7, 19], [3, 37], [1, 46], // UR UF UL UB
  [32, 16], [28, 25], [30, 43], [34, 52], // DR DF DL DB
  [23, 12], [21, 41], [50, 39], [48, 14], // FR FL BL BR
];

const cornerFacelets = [
  [8, 9, 20], [6, 18, 38], [0, 36, 47], [2, 45, 11], // URF UFL ULB UBR
  [29, 26, 15], [27, 44, 24], [33, 53, 42], [35, 17, 51], // DFR DLF DBL DRB
];

/// Màu (chỉ số mặt) của từng cạnh / góc khi đã giải.
final edgeColors = [
  for (final e in edgeFacelets) [for (final i in e) i ~/ 9]
];
final cornerColors = [
  for (final c in cornerFacelets) [for (final i in c) i ~/ 9]
];

/// Toạ độ tâm ô (mỗi trục -1..1) và pháp tuyến của facelet [i] — dùng để vẽ khối 3D.
({List<int> pos, List<int> normal}) facelet3d(int i) {
  final s = _stickers[i];
  return (pos: [s.pos.x, s.pos.y, s.pos.z], normal: [s.normal.x, s.normal.y, s.normal.z]);
}

/// (trục 0=x 1=y 2=z, dấu) của mặt — lớp nào xoay khi thực hiện nước của mặt đó.
(int, int) faceAxis(Face f) => _faceAxis[f]!;
