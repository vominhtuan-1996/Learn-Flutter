import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:learnflutter/features/graphics/brush_kind.dart';
import 'package:learnflutter/features/graphics/stroke.dart';

/// The drawing, what can be undone, and what is moving right now.
class DrawingController extends ChangeNotifier {
  static const double _burstSeconds = 1.2;
  static const int _maxSparks = 1600;

  BrushKind brush = BrushKind.neon;
  Color color = const Color(0xFF22D3EE);
  double width = 10;
  StrokeSymmetry symmetry = StrokeSymmetry.none;

  /// Every state of the drawing up to now. Clearing is a state like any other.
  final List<List<Stroke>> _history = [const []];
  int _now = 0;

  /// One stroke for each finger on the canvas.
  final Map<int, Stroke> _active = {};

  double _time = 0;

  /// How many points are shown while playing back, or null.
  double? _replayed;
  double _replaySpeed = 0;

  List<_Spark>? _sparks;
  double _burstStart = 0;

  List<Stroke> get strokes => _history[_now];

  bool get isEmpty => strokes.isEmpty && _active.isEmpty;

  bool get isReplaying => _replayed != null;

  bool get canUndo => _now > 0 && _active.isEmpty;

  bool get canRedo => _now < _history.length - 1 && _active.isEmpty;

  /// Whether [tick] has anything to do.
  bool get isMoving =>
      isReplaying ||
      _sparks != null ||
      strokes.any((stroke) => stroke.brush.isAnimated) ||
      _active.values.any((stroke) => stroke.brush.isAnimated);

  void start(int pointer, Offset at, Duration time, Size canvas) {
    _replayed = null;
    _active[pointer] = Stroke(
      brush: brush,
      color: color,
      width: width,
      seed: math.Random().nextInt(1 << 30),
      copies:
          symmetry == StrokeSymmetry.none ? const [] : symmetry.around(canvas.center(Offset.zero)),
    )..add(at, time);
    notifyListeners();
  }

  void move(int pointer, Offset at, Duration time) {
    final stroke = _active[pointer];
    if (stroke == null) return;
    stroke.add(at, time);
    notifyListeners();
  }

  void end(int pointer) {
    final stroke = _active.remove(pointer);
    if (stroke == null) return;
    stroke.finish();
    _commit([...strokes, stroke]);
  }

  void _commit(List<Stroke> next) {
    // What had been undone is gone now.
    _history
      ..removeRange(_now + 1, _history.length)
      ..add(next);
    _now++;
    notifyListeners();
  }

  void undo() => _goTo(_now - 1, canUndo);

  void redo() => _goTo(_now + 1, canRedo);

  void _goTo(int index, bool isPossible) {
    if (!isPossible) return;
    _now = index;
    _replayed = null;
    _sparks = null;
    notifyListeners();
  }

  /// Empties the canvas. With [burst] the drawing flies apart.
  void clear({required bool burst}) {
    if (strokes.isEmpty) return;
    if (burst) {
      _sparks = _sparksOf(strokes);
      _burstStart = _time;
    }
    _replayed = null;
    _commit(const []);
  }

  /// Draws everything again from the start, within a few seconds.
  void replay() {
    final total = strokes.fold(0, (sum, stroke) => sum + stroke.points.length);
    if (total == 0) return;
    _replaySpeed = total / (total / 220).clamp(1.5, 8.0);
    _replayed = 0;
    notifyListeners();
  }

  void tick(double seconds) {
    _time += seconds;
    final replayed = _replayed;
    if (replayed != null) {
      final total = strokes.fold(0, (sum, stroke) => sum + stroke.points.length);
      final next = replayed + seconds * _replaySpeed;
      _replayed = next < total ? next : null;
    }
    if (_sparks != null && _time - _burstStart > _burstSeconds) _sparks = null;
    notifyListeners();
  }

  void paint(Canvas canvas, Size size) {
    final visible = [..._visibleStrokes(), ..._active.values];
    // The eraser must only reach the drawing, not what is behind the canvas.
    final needsLayer = visible.any((stroke) => stroke.brush == BrushKind.eraser);
    if (needsLayer) canvas.saveLayer(Offset.zero & size, Paint());
    for (final stroke in visible) {
      stroke.paint(canvas, _time);
    }
    if (needsLayer) canvas.restore();
    _paintSparks(canvas);
  }

  Iterable<Stroke> _visibleStrokes() sync* {
    var left = _replayed?.floor();
    for (final stroke in strokes) {
      if (left == null) {
        yield stroke;
      } else if (left > 0) {
        yield stroke.upTo(left);
        left -= stroke.points.length;
      }
    }
  }

  static List<_Spark> _sparksOf(List<Stroke> strokes) {
    final random = math.Random();
    final places = [
      for (final stroke in strokes)
        if (stroke.brush != BrushKind.eraser)
          for (final copy in stroke.copies.isEmpty ? [null] : stroke.copies)
            for (final point in stroke.points)
              (copy == null ? point : MatrixUtils.transformPoint(copy, point), stroke),
    ];
    final step = math.max(1, (places.length / _maxSparks).ceil());
    return [
      for (var i = 0; i < places.length; i += step)
        _Spark(
          from: places[i].$1,
          velocity: Offset.fromDirection(
            random.nextDouble() * math.pi * 2,
            60 + random.nextDouble() * 380,
          ),
          color: places[i].$2.brush == BrushKind.rainbow
              ? HSVColor.fromAHSV(1, i * 3 % 360, 0.8, 1).toColor()
              : places[i].$2.color,
          size: 1.5 + random.nextDouble() * places[i].$2.width * 0.35,
        ),
    ];
  }

  void _paintSparks(Canvas canvas) {
    final sparks = _sparks;
    if (sparks == null) return;
    final age = _time - _burstStart;
    final left = (1 - age / _burstSeconds).clamp(0.0, 1.0);
    // Fast at first, then slowed by the air, while falling.
    final flown = (1 - math.exp(-3 * age)) / 3;
    final paint = Paint();
    for (final spark in sparks) {
      paint.color = spark.color.withValues(alpha: left);
      canvas.drawCircle(
        spark.from + spark.velocity * flown + Offset(0, 420 * age * age),
        spark.size * (0.4 + 0.6 * left),
        paint,
      );
    }
  }

  @override
  void dispose() {
    for (final state in _history) {
      for (final stroke in state) {
        stroke.dispose();
      }
    }
    super.dispose();
  }
}

class _Spark {
  const _Spark({
    required this.from,
    required this.velocity,
    required this.color,
    required this.size,
  });

  final Offset from;
  final Offset velocity;
  final Color color;
  final double size;
}
