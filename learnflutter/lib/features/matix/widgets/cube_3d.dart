import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/matix/widgets/space.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

/// Six ordinary widgets placed in space by one matrix each.
class Cube3D extends StatelessWidget {
  const Cube3D({super.key, required this.transform, this.size = 170, this.perspective});

  /// Moves the whole cube, without the perspective.
  final Matrix4 transform;
  final double size;

  /// Strength of entry (3, 2). 0 gives a flat, orthographic view.
  final double? perspective;

  /// Number, color, and the rotation that turns the front face into this one.
  static final _faces = <(int, List<Color>, Matrix4)>[
    (1, const [Color(0xFF6366F1), Color(0xFFA855F7)], Matrix4.identity()),
    (6, const [Color(0xFF0EA5E9), Color(0xFF2563EB)], Matrix4.rotationY(math.pi)),
    (2, const [Color(0xFFF97316), Color(0xFFEF4444)], Matrix4.rotationY(-math.pi / 2)),
    (5, const [Color(0xFF10B981), Color(0xFF0F766E)], Matrix4.rotationY(math.pi / 2)),
    (3, const [Color(0xFFF59E0B), Color(0xFFD97706)], Matrix4.rotationX(-math.pi / 2)),
    (4, const [Color(0xFFEC4899), Color(0xFFBE185D)], Matrix4.rotationX(math.pi / 2)),
  ];

  @override
  Widget build(BuildContext context) {
    final strength = perspective ?? 1 / cameraDistance;
    return Stack(
      alignment: Alignment.center,
      children: [
        for (final (number, colors, orientation) in _faces)
          if (_place(orientation) case final matrix when _isVisible(matrix, strength))
            Transform(
              alignment: Alignment.center,
              transform: perspectiveMatrix(strength)..multiply(matrix),
              child: _Face(number: number, colors: colors, size: size),
            ),
      ],
    );
  }

  Matrix4 _place(Matrix4 orientation) => transform.clone()
    ..multiply(orientation)
    ..multiply(Matrix4.translationValues(0, 0, -size / 2));

  /// A cube is convex: once the faces turned away are skipped, none can overlap another.
  static bool _isVisible(Matrix4 matrix, double strength) {
    final center = matrix.transform3(Vector3.zero());
    final normal = matrix.transform3(Vector3(0, 0, -1)) - center;
    if (strength <= 0) return normal.z < 0;
    return facesCamera(center, normal, 1 / strength);
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.number, required this.colors, required this.size});

  final int number;
  final List<Color> colors;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          border: Border.all(color: Colors.white54, width: 2),
        ),
        child: Text(
          '$number',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}
