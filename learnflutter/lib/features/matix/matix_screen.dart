import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/matix/matrix_advanced_screen.dart';
import 'package:learnflutter/features/matix/widgets/cube_3d.dart';
import 'package:learnflutter/features/matix/widgets/space.dart';

const _rotationColor = Color(0xFF6366F1);
const _translationColor = Color(0xFF10B981);
const _perspectiveColor = Color(0xFFF97316);

/// Playground for Matrix4: each slider shows which of the 16 numbers it changes.
class MatrixScreen extends StatefulWidget {
  const MatrixScreen({super.key});

  @override
  State<MatrixScreen> createState() => _MatrixScreenState();
}

class _MatrixScreenState extends State<MatrixScreen> {
  static const _initial = (
    rotateX: 0.45,
    rotateY: 0.6,
    rotateZ: 0.0,
    moveX: 0.0,
    scale: 1.0,
    perspective: 1 / cameraDistance,
  );
  static const double _radiansPerPixel = 0.01;

  var _values = _initial;

  Matrix4 get _transform => Matrix4.translationValues(_values.moveX, 0, 0)
    ..multiply(Matrix4.rotationX(_values.rotateX))
    ..multiply(Matrix4.rotationY(_values.rotateY))
    ..multiply(Matrix4.rotationZ(_values.rotateZ))
    ..multiply(Matrix4.diagonal3Values(_values.scale, _values.scale, _values.scale));

  void _update({
    double? rotateX,
    double? rotateY,
    double? rotateZ,
    double? moveX,
    double? scale,
    double? perspective,
  }) =>
      setState(() => _values = (
            rotateX: _wrap(rotateX ?? _values.rotateX),
            rotateY: _wrap(rotateY ?? _values.rotateY),
            rotateZ: _wrap(rotateZ ?? _values.rotateZ),
            moveX: moveX ?? _values.moveX,
            scale: scale ?? _values.scale,
            perspective: perspective ?? _values.perspective,
          ));

  /// Keeps an angle within the sliders' range of -180 to 180 degrees.
  static double _wrap(double angle) {
    if (angle >= -math.pi && angle <= math.pi) return angle;
    return (angle + math.pi) % (2 * math.pi) - math.pi;
  }

  @override
  Widget build(BuildContext context) {
    final cube = GestureDetector(
      behavior: HitTestBehavior.opaque,
      // The near side of the cube follows the finger.
      onPanUpdate: (details) => _update(
        rotateX: _values.rotateX + details.delta.dy * _radiansPerPixel,
        rotateY: _values.rotateY - details.delta.dx * _radiansPerPixel,
      ),
      child: ClipRect(
        child: Center(
          child: Cube3D(transform: _transform, perspective: _values.perspective),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Matrix4'),
        actions: [
          IconButton(
            tooltip: 'Đặt lại',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => setState(() => _values = _initial),
          ),
        ],
      ),
      body: SafeArea(
        child: OrientationBuilder(
          builder: (_, orientation) => Flex(
            direction: orientation == Orientation.portrait ? Axis.vertical : Axis.horizontal,
            children: [
              Expanded(flex: 4, child: cube),
              Expanded(flex: 6, child: _buildPanel(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _MatrixTable(matrix: perspectiveMatrix(_values.perspective)..multiply(_transform)),
        const SizedBox(height: 12),
        _ValueSlider(
          label: 'Xoay X',
          color: _rotationColor,
          value: _values.rotateX,
          min: -math.pi,
          max: math.pi,
          format: _degrees,
          onChanged: (value) => _update(rotateX: value),
        ),
        _ValueSlider(
          label: 'Xoay Y',
          color: _rotationColor,
          value: _values.rotateY,
          min: -math.pi,
          max: math.pi,
          format: _degrees,
          onChanged: (value) => _update(rotateY: value),
        ),
        _ValueSlider(
          label: 'Xoay Z',
          color: _rotationColor,
          value: _values.rotateZ,
          min: -math.pi,
          max: math.pi,
          format: _degrees,
          onChanged: (value) => _update(rotateZ: value),
        ),
        _ValueSlider(
          label: 'Co giãn',
          color: _rotationColor,
          value: _values.scale,
          min: 0.4,
          max: 1.4,
          format: (value) => value.toStringAsFixed(2),
          onChanged: (value) => _update(scale: value),
        ),
        _ValueSlider(
          label: 'Dịch X',
          color: _translationColor,
          value: _values.moveX,
          min: -120,
          max: 120,
          format: (value) => value.toStringAsFixed(0),
          onChanged: (value) => _update(moveX: value),
        ),
        _ValueSlider(
          label: 'Phối cảnh',
          color: _perspectiveColor,
          value: _values.perspective,
          min: 0,
          max: 0.003,
          format: (value) => value.toStringAsFixed(4),
          onChanged: (value) => _update(perspective: value),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.auto_awesome_rounded),
          label: const Text('Xem Matrix nâng cao'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MatrixAdvancedScreen()),
          ),
        ),
      ],
    );
  }

  static String _degrees(double radians) => '${(radians * 180 / math.pi).round()}°';
}

/// The 16 numbers, colored by what they do.
class _MatrixTable extends StatelessWidget {
  const _MatrixTable({required this.matrix});

  final Matrix4 matrix;

  static Color? _colorOf(int row, int column) {
    if (row == 3) return column == 3 ? null : _perspectiveColor;
    return column == 3 ? _translationColor : _rotationColor;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (var row = 0; row < 4; row++)
          Row(
            children: [
              for (var column = 0; column < 4; column++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: (_colorOf(row, column) ?? colors.outline).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _format(matrix.entry(row, column), isSmall: row == 3 && column < 3),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 6),
        const Wrap(
          spacing: 12,
          children: [
            _Legend(color: _rotationColor, label: 'Xoay, co giãn'),
            _Legend(color: _translationColor, label: 'Dịch chuyển'),
            _Legend(color: _perspectiveColor, label: 'Phối cảnh'),
          ],
        ),
      ],
    );
  }

  static String _format(double value, {required bool isSmall}) {
    final text = value.toStringAsFixed(isSmall ? 4 : 2);
    // Rounding may leave "-0.00".
    return double.parse(text) == 0 ? text.replaceFirst('-', '') : text;
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 10, color: color),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

class _ValueSlider extends StatelessWidget {
  const _ValueSlider({
    required this.label,
    required this.color,
    required this.value,
    required this.min,
    required this.max,
    required this.format,
    required this.onChanged,
  });

  final String label;
  final Color color;
  final double value;
  final double min;
  final double max;
  final String Function(double value) format;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(width: 76, child: Text(label)),
          Expanded(
            child: Slider(
              value: value,
              min: min,
              max: max,
              activeColor: color,
              semanticFormatterCallback: format,
              onChanged: onChanged,
            ),
          ),
          SizedBox(width: 56, child: Text(format(value), textAlign: TextAlign.end)),
        ],
      );
}
