import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/matix/widgets/demo_frame.dart';
import 'package:learnflutter/features/matix/widgets/space.dart';

class FoldDemo extends StatefulWidget {
  const FoldDemo({super.key});

  @override
  State<FoldDemo> createState() => _FoldDemoState();
}

class _FoldDemoState extends State<FoldDemo> with SingleTickerProviderStateMixin {
  static const int _panels = 6;

  /// Not quite a right angle, so the closed map keeps some thickness.
  static const double _maxAngle = 1.45;

  /// 0 = flat, 1 = folded.
  late final _fold = AnimationController(
    vsync: this,
    value: 0.35,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _fold.dispose();
    super.dispose();
  }

  void _toggle() {
    final target = _fold.value < 0.5 ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _fold.value = target;
    } else {
      _fold.animateTo(target, curve: Curves.easeInOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _fold,
        builder: (_, __) => DemoFrame(
          description: 'Kéo ngang để gấp hoặc mở. Mỗi nếp là một ma trận xoay quanh mép của tấm '
              'trước, góc xoay đổi dấu liên tục nên bản đồ gập thành hình đàn xếp.',
          stage: LayoutBuilder(
            builder: (_, constraints) {
              final width = math.min(constraints.maxWidth - 48, 420.0);
              final size = Size(width, math.min(constraints.maxHeight * 0.6, width * 0.75));
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _toggle,
                onHorizontalDragUpdate: (details) => _fold.value -= details.delta.dx / width,
                child: Stack(
                  alignment: Alignment.center,
                  children: [for (var i = 0; i < _panels; i++) _buildPanel(i, size)],
                ),
              );
            },
          ),
          controls: [
            Row(
              children: [
                const Text('Mở'),
                Expanded(
                  child: Slider(
                    value: _fold.value,
                    onChanged: (value) => _fold.value = value,
                  ),
                ),
                const Text('Gấp'),
              ],
            ),
          ],
        ),
      );

  Widget _buildPanel(int index, Size map) {
    final angle = _fold.value * _maxAngle;
    final isEven = index.isEven;
    final width = map.width / _panels;
    final left = (index - _panels / 2) * width * math.cos(angle);
    // Even panels start at the back and come forward, odd ones return.
    final depth = isEven ? 0.0 : -width * math.sin(angle);

    return Transform(
      key: ValueKey(index),
      alignment: Alignment.center,
      transform: perspectiveMatrix()
        ..multiply(Matrix4.rotationX(0.35 * _fold.value))
        ..multiply(Matrix4.translationValues(left, 0, depth))
        ..multiply(Matrix4.rotationY(isEven ? angle : -angle))
        // Turn around the left edge instead of the middle.
        ..multiply(Matrix4.translationValues(width / 2, 0, 0)),
      child: Container(
        width: width,
        height: map.height,
        foregroundDecoration: BoxDecoration(
          color: Colors.black.withValues(alpha: (isEven ? 0.12 : 0.5) * math.sin(angle)),
        ),
        child: ClipRect(
          child: CustomPaint(painter: _MapPainter(offset: index * width, map: map)),
        ),
      ),
    );
  }
}

/// Draws the part of the map that starts [offset] pixels from its left edge.
class _MapPainter extends CustomPainter {
  const _MapPainter({required this.offset, required this.map});

  final double offset;
  final Size map;

  @override
  void paint(Canvas canvas, Size size) {
    final width = map.width;
    final height = map.height;
    Path line(List<(double, double)> points) {
      final path = Path()..moveTo(points.first.$1 * width, points.first.$2 * height);
      for (var i = 1; i < points.length; i++) {
        final (x0, y0) = points[i - 1];
        final (x1, y1) = points[i];
        final middle = (x0 + x1) / 2 * width;
        path.cubicTo(middle, y0 * height, middle, y1 * height, x1 * width, y1 * height);
      }
      return path;
    }

    Paint stroke(Color color, double thickness) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..color = color;

    canvas
      ..translate(-offset, 0)
      ..drawRect(Offset.zero & map, Paint()..color = const Color(0xFFE7F0D8));
    for (final (x, y, w, h) in const [
      (0.06, 0.08, 0.2, 0.26),
      (0.62, 0.58, 0.28, 0.3),
      (0.4, 0.1, 0.14, 0.18),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x * width, y * height, w * width, h * height),
          const Radius.circular(18),
        ),
        Paint()..color = const Color(0xFFB7D99A),
      );
    }

    final river = line(const [(0, 0.75), (0.3, 0.55), (0.6, 0.45), (1, 0.15)]);
    final road = line(const [(0, 0.3), (0.35, 0.42), (0.65, 0.75), (1, 0.8)]);
    final trail = line(const [(0.2, 1), (0.28, 0.6), (0.5, 0.3), (0.56, 0)]);
    canvas
      ..drawPath(river, stroke(const Color(0xFF7CC4F0), 26))
      ..drawPath(road, stroke(const Color(0xFFF59E0B), 12))
      ..drawPath(road, stroke(const Color(0xFFFDE68A), 7))
      ..drawPath(trail, stroke(Colors.white, 7));
    final pin = Offset(width * 0.74, height * 0.68);
    canvas
      ..drawCircle(pin, 13, Paint()..color = const Color(0xFFDC2626))
      ..drawCircle(pin, 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.offset != offset || oldDelegate.map != map;
}
