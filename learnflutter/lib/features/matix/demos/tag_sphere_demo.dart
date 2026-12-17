import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/matix/widgets/demo_frame.dart';
import 'package:learnflutter/features/matix/widgets/space.dart';
import 'package:learnflutter/features/matix/widgets/trackball.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

/// [count] points spread evenly over a unit sphere, along a golden-angle spiral.
List<Vector3> fibonacciSphere(int count) {
  final goldenAngle = math.pi * (3 - math.sqrt(5));
  return [
    for (var i = 0; i < count; i++)
      () {
        final y = 1 - 2 * (i + 0.5) / count;
        final ring = math.sqrt(1 - y * y);
        return Vector3(math.cos(goldenAngle * i) * ring, y, math.sin(goldenAngle * i) * ring);
      }(),
  ];
}

class TagSphereDemo extends StatefulWidget {
  const TagSphereDemo({super.key});

  @override
  State<TagSphereDemo> createState() => _TagSphereDemoState();
}

class _TagSphereDemoState extends State<TagSphereDemo> {
  static const _tags = [
    'Flutter', 'Dart', 'Widget', 'Matrix4', 'Hero', 'Canvas', 'Shader', 'Bloc', //
    'Cubit', 'Riverpod', 'Sliver', 'Ticker', 'Tween', 'Curve', 'Isolate', 'Stream',
    'Future', 'Hive', 'SQLite', 'Dio', 'Route', 'Theme', 'Layout', 'Render',
    'Vertex', 'Quaternion', 'Camera', 'Map', 'Impeller', 'Skia', 'Gesture', 'State',
  ];
  static const _palette = [
    Color(0xFF38BDF8),
    Color(0xFFA78BFA),
    Color(0xFFF472B6),
    Color(0xFF34D399),
    Color(0xFFFBBF24),
  ];
  static final _points = fibonacciSphere(_tags.length);

  String? _selected;

  @override
  Widget build(BuildContext context) => DemoFrame(
        description: _selected == null
            ? 'Các chữ rải đều trên mặt cầu theo góc vàng. Vuốt mạnh để quay, chạm để chọn một chữ.'
            : 'Bạn đã chọn "$_selected". Chữ luôn quay mặt về phía bạn vì chỉ vị trí được nhân với '
                'ma trận, còn bản thân chữ thì không.',
        stage: LayoutBuilder(
          builder: (_, constraints) {
            final radius = constraints.biggest.shortestSide * 0.38;
            return Trackball(
              idleSpin: const Offset(40, 12),
              builder: (_, rotation) {
                final placed = [
                  for (final (i, point) in _points.indexed)
                    (i, rotation.transformed3(point) * radius),
                ]..sort((a, b) => b.$2.z.compareTo(a.$2.z));
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    for (final (i, position) in placed) _buildTag(i, position, radius),
                  ],
                );
              },
            );
          },
        ),
      );

  Widget _buildTag(int index, Vector3 position, double radius) {
    final nearness = (1 - position.z / radius) / 2;
    final isSelected = _tags[index] == _selected;
    return Transform.translate(
      key: ValueKey(index),
      offset: projectPoint(position, Offset.zero),
      child: Transform.scale(
        scale: 0.55 + 0.65 * nearness,
        child: GestureDetector(
          onTap: () => setState(() => _selected = _tags[index]),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              _tags[index],
              style: TextStyle(
                fontSize: 18,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                color: (isSelected ? Colors.white : _palette[index % _palette.length])
                    .withValues(alpha: 0.2 + 0.8 * nearness),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
