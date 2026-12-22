import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/rubik_solver/domain/cube.dart';
import 'package:learnflutter/features/rubik_solver/domain/cube_validator.dart';
import 'package:learnflutter/features/rubik_solver/domain/lbl_solver.dart';

List<Move> scramble(Random rng, [int n = 25]) => [
      for (var i = 0; i < n; i++) Move(Face.values[rng.nextInt(6)], 1 + rng.nextInt(3)),
    ];

void main() {
  test('200 lần xáo ngẫu nhiên: áp lời giải theo tầng thì khối về trạng thái giải', () {
    final rng = Random(42);
    var maxLen = 0, total = 0;
    for (var n = 0; n < 200; n++) {
      final c = Cube.solved()..applyAll(scramble(rng));
      expect(validateCube(c).ok, isTrue);
      final moves = solveLayerByLayer(c).expand((s) => s.moves).toList();
      final check = c.copy()..applyAll(moves);
      expect(check.isSolved, isTrue, reason: 'scramble #$n');
      maxLen = max(maxLen, moves.length);
      total += moves.length;
    }
    // Phương pháp theo tầng: dài nhưng phải trong ngưỡng hợp lý.
    expect(total / 200, lessThan(200)); // đo được ~163
    expect(maxLen, lessThan(300));
  });

  test('khối đã giải: không có bước nào', () {
    expect(solveLayerByLayer(Cube.solved()), isEmpty);
  });

  test('simplify gộp nước cùng mặt', () {
    expect(simplify(parseMoves("U U R R' F2 F2 L")).join(' '), 'U2 L');
  });

  group('validator bắt lỗi', () {
    test('sai số lượng màu', () {
      final c = Cube.solved();
      c.f[0] = Face.R.index;
      expect(validateCube(c).error, CubeError.colorCount);
    });
    test('lật 1 cạnh', () {
      final c = Cube.solved();
      final e = edgeFacelets[0];
      final t = c.f[e[0]];
      c.f[e[0]] = c.f[e[1]];
      c.f[e[1]] = t;
      expect(validateCube(c).error, CubeError.edgeFlip);
    });
    test('vặn 1 góc', () {
      final c = Cube.solved();
      final k = cornerFacelets[0];
      final v = [for (final i in k) c.f[i]];
      for (var i = 0; i < 3; i++) {
        c.f[k[i]] = v[(i + 1) % 3];
      }
      expect(validateCube(c).error, CubeError.cornerTwist);
    });
    test('tráo 2 cạnh (lỗi chẵn lẻ)', () {
      final c = Cube.solved();
      final a = edgeFacelets[0], b = edgeFacelets[1];
      for (var i = 0; i < 2; i++) {
        final t = c.f[a[i]];
        c.f[a[i]] = c.f[b[i]];
        c.f[b[i]] = t;
      }
      expect(validateCube(c).error, CubeError.parity);
    });
    test('cạnh không tồn tại (2 màu đối diện)', () {
      final c = Cube.solved();
      // UR mang U+D: đổi R1 thành D, và một ô D khác thành R để giữ đủ 9 màu.
      c.f[10] = Face.D.index;
      c.f[27] = Face.R.index;
      expect(validateCube(c).error, isNotNull);
    });
  });

  test('các ô facelet của cạnh/góc nằm cùng một quân (kiểm hình học)', () {
    // Sau một lượt xoay bất kỳ, các ô của cùng một quân vẫn đi cùng nhau => validator vẫn ok.
    for (final f in Face.values) {
      expect(validateCube(Cube.solved()..apply(Move(f, 1))).ok, isTrue, reason: f.name);
    }
  });
}
