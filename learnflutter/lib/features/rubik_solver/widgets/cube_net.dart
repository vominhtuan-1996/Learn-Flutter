import 'package:flutter/material.dart';

/// Sơ đồ khối trải phẳng hình chữ thập:   U
///                                       L F R B
///                                         D
/// Chạm một ô để gọi [onTap] (dùng ở màn duyệt để sửa màu).
class CubeNet extends StatelessWidget {
  const CubeNet({super.key, required this.facelets, required this.colors, this.suspects = const [], this.onTap});
  final List<int> facelets;
  final List<Color> colors;
  final List<int> suspects;
  final ValueChanged<int>? onTap;

  // Vị trí (cột, hàng) của từng mặt U R F D L B trên lưới 4×3.
  static const _slot = [(1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (3, 1)];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cell = (c.maxWidth / 12).clamp(0.0, (c.maxHeight.isFinite ? c.maxHeight : 1e9) / 9);
      return SizedBox(
        width: cell * 12,
        height: cell * 9,
        child: Stack(children: [
          for (var i = 0; i < 54; i++) _cell(i, cell),
        ]),
      );
    });
  }

  Widget _cell(int i, double cell) {
    final (sx, sy) = _slot[i ~/ 9];
    final r = i % 9 ~/ 3, col = i % 3;
    final suspect = suspects.contains(i);
    return Positioned(
      left: (sx * 3 + col) * cell,
      top: (sy * 3 + r) * cell,
      width: cell,
      height: cell,
      child: GestureDetector(
        onTap: onTap == null ? null : () => onTap!(i),
        child: Container(
          margin: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            color: colors[facelets[i]],
            borderRadius: BorderRadius.circular(cell * 0.15),
            border: Border.all(color: suspect ? Colors.redAccent : Colors.black54, width: suspect ? 3 : 1),
          ),
          child: i % 9 == 4 ? Icon(Icons.lock, size: cell * 0.4, color: Colors.black38) : null,
        ),
      ),
    );
  }
}
