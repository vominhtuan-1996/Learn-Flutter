import 'cube.dart';

enum CubeError {
  colorCount('Mỗi màu phải xuất hiện đúng 9 lần'),
  invalidEdge('Có cạnh không tồn tại (2 màu đối diện hoặc trùng nhau)'),
  invalidCorner('Có góc không tồn tại'),
  duplicatePiece('Có quân bị lặp — có thể đọc nhầm màu'),
  edgeFlip('Một cạnh bị lật ngược — khối bị lắp sai hoặc đọc nhầm 2 ô của một cạnh'),
  cornerTwist('Một góc bị vặn — khối bị lắp sai hoặc đọc nhầm màu ở góc'),
  parity('Hai quân bị tráo chỗ — khối bị lắp sai hoặc đọc nhầm');

  const CubeError(this.message);
  final String message;
}

class CubeValidation {
  const CubeValidation(this.error, [this.suspectFacelets = const []]);
  final CubeError? error;

  /// Các ô nghi sai để tô đỏ trên màn duyệt.
  final List<int> suspectFacelets;
  bool get ok => error == null;
}

/// Kiểm tra theo thứ tự ở spec mục 4; trả lỗi đầu tiên gặp.
CubeValidation validateCube(Cube cube) {
  final f = cube.f;
  final counts = List.filled(6, 0);
  for (final c in f) {
    counts[c]++;
  }
  if (counts.any((n) => n != 9)) {
    final wrong = [
      for (var c = 0; c < 6; c++)
        if (counts[c] != 9) c
    ];
    return CubeValidation(CubeError.colorCount, [
      for (var i = 0; i < 54; i++)
        if (wrong.contains(f[i]) && i % 9 != 4) i
    ]);
  }

  // Nhận diện cạnh: tìm cạnh chuẩn có cùng cặp màu, và hướng (0 = đúng chiều).
  final edgePerm = <int>[], edgeOri = <int>[];
  for (var pos = 0; pos < 12; pos++) {
    final a = f[edgeFacelets[pos][0]], b = f[edgeFacelets[pos][1]];
    final idx = edgeColors.indexWhere((e) => (e[0] == a && e[1] == b) || (e[0] == b && e[1] == a));
    if (idx < 0) return CubeValidation(CubeError.invalidEdge, edgeFacelets[pos]);
    edgePerm.add(idx);
    edgeOri.add(edgeColors[idx][0] == a ? 0 : 1);
  }
  final cornerPerm = <int>[], cornerOri = <int>[];
  for (var pos = 0; pos < 8; pos++) {
    final col = [for (final i in cornerFacelets[pos]) f[i]];
    // Hướng góc = vị trí của màu U/D trong 3 ô (thứ tự theo chiều kim đồng hồ).
    final ori = col.indexWhere((c) => c == Face.U.index || c == Face.D.index);
    if (ori < 0) return CubeValidation(CubeError.invalidCorner, cornerFacelets[pos]);
    final idx = cornerColors
        .indexWhere((cc) => cc[0] == col[ori] && cc[1] == col[(ori + 1) % 3] && cc[2] == col[(ori + 2) % 3]);
    if (idx < 0) return CubeValidation(CubeError.invalidCorner, cornerFacelets[pos]);
    cornerPerm.add(idx);
    cornerOri.add(ori);
  }
  if (edgePerm.toSet().length != 12) {
    return CubeValidation(CubeError.duplicatePiece, _dupes(edgePerm, edgeFacelets));
  }
  if (cornerPerm.toSet().length != 8) {
    return CubeValidation(CubeError.duplicatePiece, _dupes(cornerPerm, cornerFacelets));
  }
  if (edgeOri.fold(0, (a, b) => a + b) % 2 != 0) return const CubeValidation(CubeError.edgeFlip);
  if (cornerOri.fold(0, (a, b) => a + b) % 3 != 0) return const CubeValidation(CubeError.cornerTwist);
  if (_parity(edgePerm) != _parity(cornerPerm)) return const CubeValidation(CubeError.parity);
  return const CubeValidation(null);
}

List<int> _dupes(List<int> perm, List<List<int>> facelets) => [
      for (var i = 0; i < perm.length; i++)
        if (perm.where((p) => p == perm[i]).length > 1) ...facelets[i],
    ];

int _parity(List<int> perm) {
  var swaps = 0;
  final p = List.of(perm);
  for (var i = 0; i < p.length; i++) {
    while (p[i] != i) {
      final j = p[i];
      p[i] = p[j];
      p[j] = j;
      swaps++;
    }
  }
  return swaps % 2;
}
