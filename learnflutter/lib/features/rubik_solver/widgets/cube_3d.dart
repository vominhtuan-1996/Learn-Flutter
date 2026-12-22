import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

import '../domain/cube.dart';

/// Khối Rubik 3D vẽ bằng Canvas: 27 khối con (mặt đen) + 54 ô màu, sắp xếp theo độ sâu.
/// [move] + [progress] (0..1) vẽ lớp đang xoay giữa chừng; kéo để xoay góc nhìn.
class Cube3D extends StatefulWidget {
  const Cube3D({super.key, required this.facelets, required this.colors, this.move, this.progress = 0});
  final List<int> facelets;
  final List<Color> colors;
  final Move? move;
  final double progress;

  @override
  State<Cube3D> createState() => _Cube3DState();
}

class _Cube3DState extends State<Cube3D> {
  double _yaw = -0.6, _pitch = 0.5;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (d) => setState(() {
        _yaw += d.delta.dx * 0.01;
        _pitch = (_pitch + d.delta.dy * 0.01).clamp(-1.4, 1.4);
      }),
      child: CustomPaint(
        size: Size.infinite,
        painter: _CubePainter(widget.facelets, widget.colors, widget.move, widget.progress, _yaw, _pitch),
      ),
    );
  }
}

class _Quad {
  _Quad(this.points, this.depth, this.color, this.isSticker);
  final List<Offset> points;
  final double depth;
  final Color color;
  final bool isSticker;
}

class _CubePainter extends CustomPainter {
  _CubePainter(this.facelets, this.colors, this.move, this.progress, this.yaw, this.pitch);
  final List<int> facelets;
  final List<Color> colors;
  final Move? move;
  final double progress, yaw, pitch;

  static final _axes = [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)];

  @override
  void paint(Canvas canvas, Size size) {
    final view = Matrix4.identity()
      ..rotateX(pitch)
      ..rotateY(yaw);
    final scale = size.shortestSide / 6.2;
    final center = size.center(Offset.zero);

    // Phép quay của lớp đang chuyển động.
    Matrix4? layer;
    int? axis, sign;
    final m = move;
    if (m != null && progress > 0) {
      final (a, s) = faceAxis(m.face);
      axis = a;
      sign = s;
      final turns = m.turns == 3 ? -1 : m.turns; // X' = -90°, X2 = 180°
      // Thuận chiều nhìn từ mặt = quay âm quanh trục hướng ra ngoài của mặt đó.
      final angle = -s * turns * (math.pi / 2) * Curves.easeInOut.transform(progress);
      layer = Matrix4.identity()..rotate(_axes[a], angle);
    }
    bool moving(List<double> pos) => axis != null && (pos[axis] - sign!).abs() < 0.5;

    Offset project(Vector3 v) {
      final p = view.transform3(v.clone());
      final persp = 7 / (7 - p.z); // phối cảnh nhẹ, camera ở z = +7
      return center + Offset(p.x * scale * persp, -p.y * scale * persp);
    }

    double depthOf(Vector3 v) => view.transform3(v.clone()).z;

    final quads = <_Quad>[];
    void addQuad(List<Vector3> corners, Color color, bool sticker, Matrix4? rot) {
      final pts = [for (final c in corners) rot == null ? c : rot.transform3(c.clone())];
      final mid = pts.fold(Vector3.zero(), (a, b) => a + b) / 4;
      // Bỏ mặt quay lưng về camera (pháp tuyến hướng ra xa).
      final normal = (pts[1] - pts[0]).cross(pts[3] - pts[0]);
      final nView = view.transform3(normal.clone()) - view.transform3(Vector3.zero());
      if (nView.z <= 0) return;
      quads.add(_Quad([for (final p in pts) project(p)], depthOf(mid), color, sticker));
    }

    // Mặt đen của 27 khối con (mỗi khối cạnh 1, tâm tại toạ độ nguyên -1..1).
    for (var x = -1; x <= 1; x++) {
      for (var y = -1; y <= 1; y++) {
        for (var z = -1; z <= 1; z++) {
          final c = [x.toDouble(), y.toDouble(), z.toDouble()];
          final rot = moving(c) ? layer : null;
          for (var a = 0; a < 3; a++) {
            for (final s in [-1, 1]) {
              addQuad(_faceCorners(Vector3(c[0], c[1], c[2]), a, s, 0.5), const Color(0xFF111111), false, rot);
            }
          }
        }
      }
    }
    // 54 ô màu, hơi nhô ra khỏi mặt khối con.
    for (var i = 0; i < 54; i++) {
      final g = facelet3d(i);
      final pos = [for (final v in g.pos) v.toDouble()];
      final a = g.normal.indexWhere((v) => v != 0);
      final s = g.normal[a];
      addQuad(_faceCorners(Vector3(pos[0], pos[1], pos[2]), a, s, 0.42, lift: 0.51), colors[facelets[i]], true,
          moving(pos) ? layer : null);
    }

    quads.sort((p, q) => p.depth.compareTo(q.depth));
    final edge = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final q in quads) {
      final path = Path()..addPolygon(q.points, true);
      canvas.drawPath(path, Paint()..color = q.color);
      if (!q.isSticker) canvas.drawPath(path, edge);
    }
  }

  /// 4 đỉnh (ngược chiều kim đồng hồ nhìn từ ngoài) của mặt vuông vuông góc trục [a], phía [s].
  static List<Vector3> _faceCorners(Vector3 c, int a, int s, double half, {double lift = 0.5}) {
    final u = _axes[(a + 1) % 3] * half, v = _axes[(a + 2) % 3] * half;
    final o = c + _axes[a] * (lift * s);
    final pts = [o - u - v, o + u - v, o + u + v, o - u + v];
    return s > 0 ? pts : pts.reversed.toList();
  }

  @override
  bool shouldRepaint(_CubePainter old) => true;
}
