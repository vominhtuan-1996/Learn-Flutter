import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/rubik_solver/domain/cube.dart';

void main() {
  test('mỗi mặt xoay 4 lần trở về như cũ, X X\' triệt tiêu', () {
    for (final f in Face.values) {
      final c = Cube.solved()..applyAll(List.filled(4, Move(f, 1)));
      expect(c.isSolved, isTrue, reason: f.name);
      final d = Cube.solved()..applyAll([Move(f, 1), Move(f, 3)]);
      expect(d.isSolved, isTrue);
      expect((Cube.solved()..apply(Move(f, 1))).isSolved, isFalse);
    }
  });

  test("(R U R' U') lặp 6 lần về trạng thái giải; superflip-free scramble đảo ngược được", () {
    final c = Cube.solved();
    for (var i = 0; i < 6; i++) {
      c.applyAll(parseMoves("R U R' U'"));
    }
    expect(c.isSolved, isTrue);
    final s = parseMoves("R U2 F' L D B2 R' U L2 F D' B");
    final d = Cube.solved()
      ..applyAll(s)
      ..applyAll(s.reversed.map((m) => m.inverse));
    expect(d.isSolved, isTrue);
  });

  test('U thuận chiều đưa hàng trên của F sang L (đúng quy ước)', () {
    final c = Cube.solved()..apply(Move.parse('U'));
    // Hàng trên mặt L (36..38) giờ mang màu F.
    expect(c.f.sublist(36, 39), [Face.F.index, Face.F.index, Face.F.index]);
    final r = Cube.solved()..apply(Move.parse('R'));
    // R thuận: cột phải của F đi lên U -> U2, U5, U8 mang màu F.
    expect([r.f[2], r.f[5], r.f[8]], [Face.F.index, Face.F.index, Face.F.index]);
    final f = Cube.solved()..apply(Move.parse('F'));
    // F thuận: hàng dưới của U đi sang cột trái của R.
    expect([f.f[9], f.f[12], f.f[15]], [Face.U.index, Face.U.index, Face.U.index]);
  });

  test('rot90 bốn lần trả về ma trận gốc; fromFaces ghép theo ô tâm', () {
    final m = List.generate(9, (i) => i);
    expect(rot90(m), [6, 3, 0, 7, 4, 1, 8, 5, 2]);
    expect(rot90(m, 4), m);
    const colors = ['W', 'R', 'G', 'Y', 'O', 'B'];
    final cube = Cube.fromFaces([for (final c in colors) List.filled(9, c.codeUnitAt(0))]);
    expect(cube.isSolved, isTrue);
  });
}
