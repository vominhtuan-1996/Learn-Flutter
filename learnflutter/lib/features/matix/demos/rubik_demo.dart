import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/matix/models/rubik_cube.dart';
import 'package:learnflutter/features/matix/widgets/demo_frame.dart';
import 'package:learnflutter/features/matix/widgets/space.dart';
import 'package:learnflutter/features/matix/widgets/trackball.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

class RubikDemo extends StatefulWidget {
  const RubikDemo({super.key});

  @override
  State<RubikDemo> createState() => _RubikDemoState();
}

class _RubikDemoState extends State<RubikDemo> with SingleTickerProviderStateMixin {
  static const _handTurn = Duration(milliseconds: 220);
  static const _autoTurn = Duration(milliseconds: 90);

  /// Drag length that decides which way a layer turns.
  static const double _decideDistance = 12;

  final _cube = RubikCube();
  final _queue = Queue<RubikMove>();
  late final _turn = AnimationController(vsync: this, duration: _handTurn);
  Matrix4 _view = Matrix4.rotationX(0.5)..multiply(Matrix4.rotationY(0.65));
  RubikMove? _current;

  _Sticker? _grabbed;
  Offset _dragged = Offset.zero;

  bool get _isBusy => _current != null;

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  Future<void> _play(Iterable<RubikMove> moves, Duration duration) async {
    _queue.addAll(moves);
    if (_isBusy) return;
    _turn.duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
    while (_queue.isNotEmpty) {
      final move = _queue.removeFirst();
      setState(() => _current = move);
      try {
        await _turn.forward(from: 0).orCancel;
      } on TickerCanceled {
        return; // Left the screen mid-turn.
      }
      _cube.apply(move);
      _turn.value = 0;
    }
    setState(() => _current = null);
  }

  void _scramble() => unawaited(_play(RubikCube.scramble(math.Random()), _autoTurn));

  void _solve() =>
      unawaited(_play([for (final move in _cube.history.reversed) move.inverse], _autoTurn));

  _Scene _scene(Size size) => _Scene(
        cube: _cube,
        view: _view,
        size: size,
        move: _current,
        progress: Curves.easeInOut.transform(_turn.value),
      );

  void _onPanUpdate(DragUpdateDetails details, Size size) {
    final grabbed = _grabbed;
    if (grabbed == null) {
      setState(() => _view = Trackball.turn(details.delta)..multiply(_view));
      return;
    }
    _dragged += details.delta;
    if (_isBusy || _dragged.distance < _decideDistance) return;
    final move = _scene(size).moveFor(grabbed, _dragged);
    _grabbed = null;
    _dragged = Offset.zero;
    if (move != null) unawaited(_play([move], _handTurn));
  }

  @override
  Widget build(BuildContext context) {
    final isSolved = _cube.isSolved && !_isBusy;
    return DemoFrame(
      description: 'Vuốt trên ô màu để xoay một lớp, kéo vùng trống để xoay cả khối. Mỗi khối con '
          'giữ một Matrix4; xoay lớp là nhân thêm một ma trận 90 độ vào 9 khối.',
      stage: LayoutBuilder(
        builder: (_, constraints) {
          final size = constraints.biggest;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) {
              _dragged = Offset.zero;
              _grabbed = _isBusy ? null : _scene(size).stickerAt(details.localPosition);
            },
            onPanUpdate: (details) => _onPanUpdate(details, size),
            child: AnimatedBuilder(
              animation: _turn,
              builder: (_, __) => CustomPaint(size: size, painter: _RubikPainter(_scene(size))),
            ),
          );
        },
      ),
      controls: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.shuffle_rounded),
                label: const Text('Xáo'),
                onPressed: _isBusy ? null : _scramble,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                icon: Icon(isSolved ? Icons.check_circle_rounded : Icons.auto_fix_high_rounded),
                label: Text(isSolved ? 'Đã xong' : 'Giải'),
                onPressed: _isBusy || isSolved ? null : _solve,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A visible square: its outline on screen plus where it sits on the cube.
class _Sticker {
  const _Sticker({
    required this.outline,
    required this.depth,
    required this.color,
    required this.position,
    required this.normal,
    required this.light,
  });

  final Path outline;
  final double depth;

  /// Null for the black plastic between the stickers.
  final Color? color;

  /// Center and direction in cube space, before the view rotation.
  final Vector3 position;
  final Vector3 normal;
  final double light;
}

/// Everything on screen at one moment. Painting and touch share it, so they always agree.
class _Scene {
  _Scene({
    required this.cube,
    required this.view,
    required this.size,
    required this.move,
    required this.progress,
  });

  /// Right, left, down, up, back, front: the order of [RubikCube.directions].
  static const _colors = [
    Color(0xFFDC2626),
    Color(0xFFF97316),
    Color(0xFFFDE047),
    Color(0xFFF8FAFC),
    Color(0xFF2563EB),
    Color(0xFF16A34A),
  ];
  static const double _stickerSize = 0.86;

  final RubikCube cube;
  final Matrix4 view;
  final Size size;
  final RubikMove? move;
  final double progress;

  double get _unit => size.shortestSide * 0.175;

  Offset _project(Vector3 point) =>
      projectPoint(view.transformed3(point) * _unit, size.center(Offset.zero));

  /// Visible squares, farthest first.
  late final List<_Sticker> stickers = _build();

  List<_Sticker> _build() {
    final camera = Vector3(0, 0, -cameraDistance);
    final toLight = Vector3(-0.4, -0.7, -0.6)..normalize();
    final result = <_Sticker>[];
    for (final cubie in cube.cubies) {
      final turning = move != null && cube.isInLayer(cubie, move!);
      final matrix = turning ? move!.rotation(progress).multiplied(cubie.matrix) : cubie.matrix;
      for (final (index, direction) in RubikCube.directions.indexed) {
        final normal = matrix.rotated3(direction);
        final center = matrix.transformed3(cubie.home + direction * 0.5);
        final seenNormal = view.rotated3(normal);
        final seenCenter = view.transformed3(center) * _unit;
        if (!facesCamera(seenCenter, seenNormal)) continue;

        final depth = (seenCenter - camera).length;
        final light = 0.72 + 0.28 * math.max(0, seenNormal.dot(toLight));
        final u = matrix.rotated3(Vector3(direction.y, direction.z, direction.x));
        final v = normal.cross(u);
        Path square(double side) => Path()
          ..addPolygon([
            for (final (a, b) in const [(-1, -1), (1, -1), (1, 1), (-1, 1)])
              _project(center + u * (a * side / 2) + v * (b * side / 2)),
          ], true);

        _Sticker sticker(double side, Color? color, [double lift = 0]) => _Sticker(
              outline: square(side),
              depth: depth - lift,
              color: color,
              position: center,
              normal: normal,
              light: light,
            );
        result.add(sticker(1, null));
        if (RubikCube.hasSticker(cubie, direction)) {
          // Lifted so the sort keeps it right above its own plastic.
          result.add(sticker(_stickerSize, _colors[index], 0.01));
        }
      }
    }
    return result..sort((a, b) => b.depth.compareTo(a.depth));
  }

  _Sticker? stickerAt(Offset point) {
    for (final sticker in stickers.reversed) {
      if (sticker.outline.contains(point)) return sticker;
    }
    return null;
  }

  /// The turn that carries [sticker] along [drag].
  RubikMove? moveFor(_Sticker sticker, Offset drag) {
    final normal = sticker.normal.clone()..round();
    RubikMove? best;
    var bestMatch = 0.0;
    for (final direction in RubikCube.directions) {
      if (direction.dot(normal) != 0) continue;
      final onScreen = _project(sticker.position + direction) - _project(sticker.position);
      final match = (onScreen.dx * drag.dx + onScreen.dy * drag.dy) / onScreen.distance;
      if (match <= bestMatch) continue;
      // Turning around normal x direction moves this face towards direction.
      final axis = normal.cross(direction);
      final index = [axis.x, axis.y, axis.z].indexWhere((value) => value != 0);
      bestMatch = match;
      best = RubikMove(index, sticker.position[index].round(), axis[index].round());
    }
    return best;
  }
}

class _RubikPainter extends CustomPainter {
  const _RubikPainter(this.scene);

  final _Scene scene;

  @override
  void paint(Canvas canvas, Size size) {
    for (final sticker in scene.stickers) {
      final color = sticker.color ?? const Color(0xFF111827);
      canvas.drawPath(
        sticker.outline,
        Paint()..color = Color.lerp(Colors.black, color, sticker.light)!,
      );
    }
  }

  @override
  bool shouldRepaint(_RubikPainter oldDelegate) => true;
}
