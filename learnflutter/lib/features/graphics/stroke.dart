import 'dart:math' as math;
import 'dart:ui' show Picture, PictureRecorder, lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:learnflutter/features/graphics/brush_kind.dart';

/// Repeats every stroke around the middle of the canvas.
enum StrokeSymmetry {
  none('Tắt', 1, false),
  mirror('Gương đôi', 1, true),
  six('Vạn hoa 6', 6, true),
  ten('Vạn hoa 10', 10, true);

  const StrokeSymmetry(this.title, this.turns, this.isMirrored);

  final String title;
  final int turns;
  final bool isMirrored;

  List<Matrix4> around(Offset center) => [
        for (var i = 0; i < turns; i++)
          for (final side in isMirrored ? const [1.0, -1.0] : const [1.0])
            Matrix4.translationValues(center.dx, center.dy, 0)
              ..rotateZ(i * math.pi * 2 / turns)
              ..multiply(Matrix4.diagonal3Values(side, 1, 1))
              ..multiply(Matrix4.translationValues(-center.dx, -center.dy, 0)),
      ];
}

/// The way of one finger over the canvas, in evenly spaced points.
class Stroke {
  Stroke({
    required this.brush,
    required this.color,
    required this.width,
    required this.seed,
    this.copies = const [],
  });

  /// Space between points. Brushes rely on it to spread their shapes evenly.
  static const double spacing = 4;

  /// Speed, in pixels per millisecond, that counts as fast.
  static const double _fast = 2.5;

  final BrushKind brush;
  final Color color;
  final double width;

  /// Makes brushes with chance look the same in every frame.
  final int seed;

  /// Where else this stroke appears. Empty: only where it was drawn.
  final List<Matrix4> copies;

  final List<Offset> points = [];

  /// 0 for slow to 1 for fast, at each point.
  final List<double> speeds = [];

  Duration? _lastTime;
  Offset? _lastRaw;
  Picture? _picture;
  bool _isFinished = false;

  bool get isFinished => _isFinished;

  math.Random get random => math.Random(seed);

  void add(Offset raw, Duration time) {
    if (points.isEmpty) {
      points.add(raw);
      speeds.add(0);
      _lastRaw = raw;
      _lastTime = time;
      return;
    }
    final milliseconds = (time - _lastTime!).inMicroseconds / 1000;
    final speed = milliseconds <= 0
        ? speeds.last
        : ((raw - _lastRaw!).distance / milliseconds / _fast).clamp(0.0, 1.0);
    _lastRaw = raw;
    _lastTime = time;
    // Going only part of the way takes the corners off.
    _lineTo(Offset.lerp(points.last, raw, 0.6)!, lerpDouble(speeds.last, speed, 0.3)!);
  }

  void _lineTo(Offset target, double speed) {
    final from = points.last;
    final fromSpeed = speeds.last;
    final steps = (target - from).distance ~/ spacing;
    for (var i = 1; i <= steps; i++) {
      final share = i * spacing / (target - from).distance;
      points.add(Offset.lerp(from, target, share)!);
      speeds.add(lerpDouble(fromSpeed, speed, share)!);
    }
  }

  /// Runs out to where the finger left the canvas.
  void finish() {
    if (_isFinished || points.isEmpty) return;
    _lineTo(_lastRaw!, speeds.last);
    _isFinished = true;
  }

  /// The first [count] points, for playing the drawing back.
  Stroke upTo(int count) {
    if (count >= points.length) return this;
    return Stroke(brush: brush, color: color, width: width, seed: seed, copies: copies)
      ..points.addAll(points.take(count))
      ..speeds.addAll(speeds.take(count));
  }

  /// A smooth line through the points.
  Path get path {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final middle = (points[i] + points[i + 1]) / 2;
      path.quadraticBezierTo(points[i].dx, points[i].dy, middle.dx, middle.dy);
    }
    // For a tap this is a line of no length, which round caps turn into a dot.
    path.lineTo(points.last.dx, points.last.dy);
    return path;
  }

  /// The direction of travel at point [index], of length 1.
  Offset directionAt(int index) {
    final way = points[math.min(index + 2, points.length - 1)] - points[math.max(index - 2, 0)];
    return way == Offset.zero ? const Offset(1, 0) : way / way.distance;
  }

  void paint(Canvas canvas, double time) {
    if (points.isEmpty) return;
    if (!_isFinished || brush.isAnimated) return _paintCopies(canvas, time);
    // It will never change again.
    canvas.drawPicture(_picture ??= _record());
  }

  Picture _record() {
    final recorder = PictureRecorder();
    _paintCopies(Canvas(recorder), 0);
    return recorder.endRecording();
  }

  void _paintCopies(Canvas canvas, double time) {
    if (copies.isEmpty) return brush.paint(canvas, this, time);
    for (final copy in copies) {
      canvas
        ..save()
        ..transform(copy.storage);
      brush.paint(canvas, this, time);
      canvas.restore();
    }
  }

  void dispose() {
    _picture?.dispose();
    _picture = null;
  }
}
