import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/rubik_solver/cubit/rubik_solver_cubit.dart';
import 'package:learnflutter/features/rubik_solver/cubit/rubik_solver_state.dart';
import 'package:learnflutter/features/rubik_solver/domain/color_classifier.dart';
import 'package:learnflutter/features/rubik_solver/domain/cube.dart';

// Màu thật hơi lệch: đỏ/cam gần nhau, trắng/vàng gần nhau.
const _rgb = [(235, 235, 230), (190, 20, 30), (20, 150, 60), (230, 210, 40), (240, 110, 20), (20, 70, 180)];

List<Lab> _noisyFace(Cube c, int face, Random rng) => [
      for (var i = 0; i < 9; i++)
        () {
          final (r, g, b) = _rgb[c.f[face * 9 + i]];
          int n(int v) => (v + rng.nextInt(41) - 20).clamp(0, 255);
          final k = 0.8 + rng.nextDouble() * 0.3; // độ sáng thay đổi theo vị trí
          return Lab.fromRgb(n((r * k).round()), n((g * k).round()), n((b * k).round()));
        }(),
    ];

void main() {
  test('nhận màu cân bằng: 54 mẫu có nhiễu mạnh vẫn đúng ≥ 99% ô (sai thì sửa ở màn duyệt)', () {
    final rng = Random(5);
    var wrong = 0, perfect = 0;
    const runs = 30;
    for (var n = 0; n < runs; n++) {
      final cube = Cube.solved()
        ..applyAll([for (var i = 0; i < 20; i++) Move(Face.values[rng.nextInt(6)], 1 + rng.nextInt(3))]);
      final samples = [for (var f = 0; f < 6; f++) ..._noisyFace(cube, f, rng)];
      final got = classifyFacelets(samples);
      final w = [
        for (var i = 0; i < 54; i++)
          if (got[i] != cube.f[i]) i
      ].length;
      wrong += w;
      if (w == 0) perfect++;
    }
    expect(wrong / (runs * 54), lessThan(0.01));
    expect(perfect, greaterThanOrEqualTo(runs * 0.8));
  });

  test('cubit: chụp đủ 6 mặt theo thứ tự quét -> duyệt hợp lệ -> giải ra lời giải đúng', () {
    final rng = Random(9);
    final cube = Cube.solved()..applyAll(parseMoves("R U2 F' L D B2 R' U L2 F D' B U R2"));
    final cubit = RubikSolverCubit();
    for (final s in scanOrder) {
      cubit.captureFace(_noisyFace(cube, s.face.index, rng), const Color(0xFF000000));
    }
    expect(cubit.state.phase, SolverPhase.review);
    expect(cubit.state.validation.ok, isTrue);
    expect(cubit.state.facelets, cube.f);
    cubit.solve();
    expect(cubit.state.phase, SolverPhase.solution);
    final check = Cube(cubit.state.facelets)..applyAll(cubit.state.stages.expand((s) => s.moves));
    expect(check.isSolved, isTrue);
  });

  test('cubit tự sửa mặt U/D bị chụp lệch 90°', () {
    final rng = Random(11);
    final cube = Cube.solved()..applyAll(parseMoves("F R U R' U' F' L2 D B"));
    final cubit = RubikSolverCubit();
    for (final s in scanOrder) {
      var cells = _noisyFace(cube, s.face.index, rng);
      if (s.face == Face.U) cells = rot90(cells); // người dùng cầm lệch mặt trên
      cubit.captureFace(cells, const Color(0xFF000000));
    }
    expect(cubit.state.validation.ok, isTrue);
    expect(cubit.state.facelets, cube.f);
  });

  test('sửa màu ở màn duyệt: chạm ô đổi màu và kiểm tra lại', () {
    final cubit = RubikSolverCubit();
    final rng = Random(1);
    for (final s in scanOrder) {
      cubit.captureFace(_noisyFace(Cube.solved(), s.face.index, rng), const Color(0xFF000000));
    }
    cubit.cycleColor(0);
    expect(cubit.state.validation.ok, isFalse);
    for (var i = 0; i < 5; i++) {
      cubit.cycleColor(0);
    }
    expect(cubit.state.validation.ok, isTrue);
    cubit.cycleColor(4); // ô tâm: không đổi
    expect(cubit.state.facelets[4], Face.U.index);
  });
}
