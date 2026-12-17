import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:learnflutter/features/matix/widgets/demo_frame.dart';
import 'package:learnflutter/features/matix/widgets/space.dart';
import 'package:learnflutter/features/matix/widgets/trackball.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3, Vector4;

/// Rotation by [angle] in the plane of two axes (0 = x, 1 = y, 2 = z, 3 = w).
Matrix4 planeRotation(int a, int b, double angle) => Matrix4.identity()
  ..setEntry(a, a, math.cos(angle))
  ..setEntry(b, b, math.cos(angle))
  ..setEntry(a, b, -math.sin(angle))
  ..setEntry(b, a, math.sin(angle));

class TesseractDemo extends StatefulWidget {
  const TesseractDemo({super.key});

  @override
  State<TesseractDemo> createState() => _TesseractDemoState();
}

class _TesseractDemoState extends State<TesseractDemo> with SingleTickerProviderStateMixin {
  static const _planes = <String, (int, int)>{
    'XY': (0, 1),
    'XZ': (0, 2),
    'YZ': (1, 2),
    'XW': (0, 3),
    'YW': (1, 3),
    'ZW': (2, 3),
  };
  static const double _radiansPerSecond = 0.7;

  late final Ticker _ticker = createTicker(_onTick);
  final _active = {'XW', 'YZ'};
  Matrix4 _rotation = planeRotation(0, 3, 0.4);
  Duration _last = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    if (_active.isEmpty) return;
    setState(() {
      for (final name in _active) {
        final (a, b) = _planes[name]!;
        _rotation = planeRotation(a, b, _radiansPerSecond * dt)..multiply(_rotation);
      }
    });
  }

  @override
  Widget build(BuildContext context) => DemoFrame(
        description: 'Matrix4 thường dùng cho 3D, nhưng 4x4 cũng vừa đủ để xoay một vật 4 chiều. '
            'Bật XW, YW hoặc ZW để thấy khối trong lộn ra ngoài. Kéo để đổi góc nhìn.',
        stage: Trackball(
          initial: Matrix4.rotationX(0.35)..multiply(Matrix4.rotationY(0.4)),
          builder: (_, view) => CustomPaint(
            size: Size.infinite,
            painter: _TesseractPainter(rotation: _rotation, view: view),
          ),
        ),
        controls: [
          Wrap(
            spacing: 8,
            children: [
              for (final name in _planes.keys)
                FilterChip(
                  label: Text(name),
                  selected: _active.contains(name),
                  onSelected: (selected) => setState(
                    () => selected ? _active.add(name) : _active.remove(name),
                  ),
                ),
            ],
          ),
        ],
      );
}

class _TesseractPainter extends CustomPainter {
  _TesseractPainter({required this.rotation, required this.view});

  /// Distance of the 4D camera along w, in half-edges.
  static const double _cameraW = 3;

  final Matrix4 rotation;
  final Matrix4 view;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide * 0.17;
    final center = size.center(Offset.zero);

    // Corner i has +1 or -1 on each axis, following the bits of i.
    final corners = [
      for (var i = 0; i < 16; i++)
        rotation.transformed(Vector4(
          i & 1 == 0 ? -1 : 1,
          i & 2 == 0 ? -1 : 1,
          i & 4 == 0 ? -1 : 1,
          i & 8 == 0 ? -1 : 1,
        )),
    ];
    // First projection, 4D to 3D: larger w is closer to the 4D camera, so it looks bigger.
    final solid = [
      for (final corner in corners)
        view.transformed3(
          Vector3(corner.x, corner.y, corner.z) * (_cameraW / (_cameraW - corner.w) * scale),
        ),
    ];
    final points = [for (final point in solid) projectPoint(point, center)];

    Color colorOf(double w) =>
        Color.lerp(const Color(0xFF6366F1), const Color(0xFF22D3EE), (w / 2 + 0.5).clamp(0, 1))!;

    final edges = [
      for (var i = 0; i < 16; i++)
        for (var axis = 0; axis < 4; axis++)
          if (i & (1 << axis) == 0) (i, i | (1 << axis)),
    ]..sort((a, b) => (solid[b.$1].z + solid[b.$2].z).compareTo(solid[a.$1].z + solid[a.$2].z));

    for (final (from, to) in edges) {
      final color = colorOf((corners[from].w + corners[to].w) / 2);
      canvas
        ..drawLine(
          points[from],
          points[to],
          Paint()
            ..color = color.withValues(alpha: 0.22)
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round,
        )
        ..drawLine(
          points[from],
          points[to],
          Paint()
            ..color = color
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
        );
    }
    for (var i = 0; i < 16; i++) {
      canvas.drawCircle(points[i], 5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_TesseractPainter oldDelegate) => true;
}
