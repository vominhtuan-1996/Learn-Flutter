import 'dart:math' as math;
import 'dart:ui' show PointMode, lerpDouble;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/graphics/stroke.dart';

const _tau = math.pi * 2;

Paint _line(Color color, double width, {double blur = 0}) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width
  ..color = color
  ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;

Color _lighter(Color color, double share) => Color.lerp(color, Colors.white, share)!;

Color _darker(Color color, double share) => Color.lerp(color, Colors.black, share)!;

Offset _across(Offset direction) => Offset(-direction.dy, direction.dx);

/// 0 to 1 and back, [speed] times a second.
double _wave(double time, double speed, [double phase = 0]) =>
    (1 + math.sin((time * speed + phase) * _tau)) / 2;

/// Thin where the finger is fast, pointed at both ends.
void penBrush(Canvas canvas, Stroke stroke, double time) {
  final points = stroke.points;
  final paint = _line(stroke.color, stroke.width);
  if (points.length < 3) {
    canvas.drawPath(stroke.path, paint);
    return;
  }
  for (var i = 1; i < points.length; i++) {
    final ends = math.min(i, points.length - 1 - i) / 8;
    paint.strokeWidth = stroke.width *
        lerpDouble(1.25, 0.4, stroke.speeds[i])! *
        lerpDouble(0.35, 1, ends.clamp(0.0, 1.0))!;
    canvas.drawLine(points[i - 1], points[i], paint);
  }
}

/// One even layer, however often the stroke crosses itself.
void markerBrush(Canvas canvas, Stroke stroke, double time) =>
    canvas.drawPath(stroke.path, _line(stroke.color.withValues(alpha: 0.4), stroke.width * 2.6));

/// Takes away what has been drawn. The canvas needs a layer for this.
void eraserBrush(Canvas canvas, Stroke stroke, double time) => canvas.drawPath(
      stroke.path,
      _line(Colors.black, stroke.width * 3)..blendMode = BlendMode.clear,
    );

/// A glass tube with a glow that breathes.
void neonBrush(Canvas canvas, Stroke stroke, double time) {
  final path = stroke.path;
  final glow = 0.65 + 0.35 * _wave(time, 0.7, stroke.seed * 0.13);
  final width = stroke.width;
  canvas
    ..drawPath(
        path, _line(stroke.color.withValues(alpha: 0.45 * glow), width * 3, blur: width * 1.4))
    ..drawPath(path, _line(stroke.color.withValues(alpha: glow), width * 1.3, blur: width * 0.35))
    ..drawPath(path, _line(_lighter(stroke.color, 0.8), width * 0.5));
}

/// Colors that flow along the line.
void rainbowBrush(Canvas canvas, Stroke stroke, double time) {
  final points = stroke.points;
  final paint = _line(Colors.white, stroke.width * 1.2);
  Color colorAt(int index) =>
      HSVColor.fromAHSV(1, (index * 3 - time * 140) % 360, 0.8, 1).toColor();
  if (points.length == 1) {
    canvas.drawPath(stroke.path, paint..color = colorAt(0));
    return;
  }
  for (var i = 0; i < points.length - 1; i += 2) {
    paint.color = colorAt(i);
    canvas.drawLine(points[i], points[math.min(i + 2, points.length - 1)], paint);
  }
}

/// Flames rise from the line: red outside, yellow at the heart.
void fireBrush(Canvas canvas, Stroke stroke, double time) {
  final width = stroke.width;
  canvas.drawPath(
    stroke.path,
    _line(const Color(0xCCEA580C), width * 1.6, blur: width * 0.8),
  );
  for (final (color, share, reach) in const [
    (Color(0xFFDC2626), 1.0, 4.4),
    (Color(0xFFF97316), 0.74, 3.4),
    (Color(0xFFFDE047), 0.46, 2.2),
  ]) {
    // The same flames each time, only smaller.
    final random = stroke.random;
    final layer = Path();
    for (final point in stroke.points) {
      final life = (time * (0.8 + random.nextDouble() * 0.7) + random.nextDouble()) % 1;
      final sway = math.sin(time * 5 + point.dx * 0.04 + life * 4) * width * 0.55 * life;
      final at =
          point + Offset(sway + (random.nextDouble() - 0.5) * width * 0.5, -life * width * reach);
      final radius = width * 0.8 * share * (1 - life);
      // A drop with its tip up.
      layer
        ..addOval(Rect.fromCircle(center: at, radius: radius))
        ..addPolygon([
          at + Offset(-radius * 0.9, -radius * 0.4),
          at + Offset(0, -radius * 2.4),
          at + Offset(radius * 0.9, -radius * 0.4),
        ], true);
    }
    canvas.drawPath(layer, Paint()..color = color.withValues(alpha: 0.85));
  }
}

/// A bolt that jumps to a new shape many times a second.
void lightningBrush(Canvas canvas, Stroke stroke, double time) {
  final random = math.Random(stroke.seed + (time * 14).floor());
  final points = stroke.points;
  final width = stroke.width;
  final bolt = Path()..moveTo(points.first.dx, points.first.dy);
  final branches = Path();
  for (var i = 4; i < points.length - 1; i += 4) {
    final across = _across(stroke.directionAt(i));
    final at = points[i] + across * ((random.nextDouble() - 0.5) * width * 2.6);
    bolt.lineTo(at.dx, at.dy);
    if (random.nextDouble() < 0.16) {
      final side = random.nextBool() ? 1.0 : -1.0;
      var tip = at;
      branches.moveTo(tip.dx, tip.dy);
      for (var step = 0; step < 3; step++) {
        tip += across * (side * width * (0.8 + random.nextDouble())) +
            stroke.directionAt(i) * ((random.nextDouble() - 0.2) * width * 1.6);
        branches.lineTo(tip.dx, tip.dy);
      }
    }
  }
  bolt.lineTo(points.last.dx, points.last.dy);
  canvas
    ..drawPath(bolt, _line(stroke.color.withValues(alpha: 0.7), width * 1.3, blur: width * 0.9))
    ..drawPath(branches, _line(_lighter(stroke.color, 0.3), width * 0.16))
    ..drawPath(bolt, _line(_lighter(stroke.color, 0.85), width * 0.32));
}

/// Little stars that twinkle one after another.
void glitterBrush(Canvas canvas, Stroke stroke, double time) {
  final random = stroke.random;
  final width = stroke.width;
  canvas.drawPath(stroke.path, _line(stroke.color.withValues(alpha: 0.35), width * 0.5));
  for (final point in stroke.points) {
    final center =
        point + Offset.fromDirection(random.nextDouble() * _tau, width * 1.8 * random.nextDouble());
    final size = width * (0.25 + random.nextDouble() * 0.65);
    final light = math.pow(_wave(time, 0.9, random.nextDouble()), 3).toDouble();
    final star = Path();
    for (var corner = 0; corner < 8; corner++) {
      final reach = size * (0.35 + 0.65 * light) * (corner.isEven ? 1 : 0.25);
      final at = center + Offset.fromDirection(corner * math.pi / 4, reach);
      corner == 0 ? star.moveTo(at.dx, at.dy) : star.lineTo(at.dx, at.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = _lighter(stroke.color, 0.15 + 0.8 * light));
  }
}

/// Soap bubbles that bob up and down.
void bubblesBrush(Canvas canvas, Stroke stroke, double time) {
  final random = stroke.random;
  final width = stroke.width;
  for (var i = 0; i < stroke.points.length; i += 4) {
    final radius = width * (0.35 + random.nextDouble() * 1.1);
    final phase = random.nextDouble();
    final center = stroke.points[i] +
        Offset(
          (random.nextDouble() - 0.5) * width * 3,
          (random.nextDouble() - 0.5) * width * 3 + (_wave(time, 0.35, phase) - 0.5) * width * 1.4,
        );
    final tint = HSVColor.fromColor(stroke.color);
    final color = tint.withHue((tint.hue + (phase - 0.5) * 70) % 360).toColor();
    canvas
      ..drawCircle(center, radius, Paint()..color = color.withValues(alpha: 0.18))
      ..drawCircle(center, radius, _line(color.withValues(alpha: 0.85), math.max(1, radius * 0.09)))
      ..drawCircle(
        center + Offset(-radius * 0.35, -radius * 0.4),
        radius * 0.2,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
  }
}

/// A broad nib held at a fixed angle.
void calligraphyBrush(Canvas canvas, Stroke stroke, double time) {
  final nib = Offset.fromDirection(-math.pi / 4, stroke.width * 1.1);
  final points = stroke.points;
  final fill = Paint()..color = stroke.color;
  // Closes the hairlines between the pieces.
  final edge = _line(stroke.color, math.max(1, stroke.width * 0.12));
  if (points.length == 1) {
    canvas.drawLine(points.first - nib, points.first + nib, edge);
    return;
  }
  for (var i = 1; i < points.length; i++) {
    final piece = Path()
      ..addPolygon(
          [points[i - 1] - nib, points[i - 1] + nib, points[i] + nib, points[i] - nib], true);
    canvas
      ..drawPath(piece, fill)
      ..drawPath(piece, edge);
  }
}

/// Thin washes over each other, with uneven edges where the paint collects.
void watercolorBrush(Canvas canvas, Stroke stroke, double time) {
  final width = stroke.width;
  for (var wash = 0; wash < 6; wash++) {
    final random = math.Random(stroke.seed + wash);
    final path = Path();
    var drift = Offset.zero;
    for (var i = 0; i < stroke.points.length; i += 3) {
      drift = drift * 0.7 +
          Offset(random.nextDouble() - 0.5, random.nextDouble() - 0.5) * (width * 0.55);
      final at = stroke.points[i] + drift;
      i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
    }
    path.lineTo(stroke.points.last.dx, stroke.points.last.dy);
    canvas.drawPath(
      path,
      _line(
        _darker(stroke.color, wash * 0.04).withValues(alpha: 0.13),
        width * (3.4 - wash * 0.42),
        blur: wash == 0 ? width * 0.3 : width * 0.06,
      ),
    );
  }
}

/// Paint from a can: denser in the middle, and where the finger is slow.
void sprayBrush(Canvas canvas, Stroke stroke, double time) {
  final random = stroke.random;
  final fine = <Offset>[];
  final coarse = <Offset>[];
  for (var i = 0; i < stroke.points.length; i++) {
    final count = lerpDouble(16, 7, stroke.speeds[i])!.round();
    for (var dot = 0; dot < count; dot++) {
      final reach = stroke.width * 2.4 * random.nextDouble() * random.nextDouble();
      final at = stroke.points[i] + Offset.fromDirection(random.nextDouble() * _tau, reach);
      (dot % 5 == 0 ? coarse : fine).add(at);
    }
  }
  canvas
    ..drawPoints(PointMode.points, fine, _line(stroke.color.withValues(alpha: 0.55), 1.4))
    ..drawPoints(PointMode.points, coarse, _line(stroke.color.withValues(alpha: 0.8), 2.4));
}

/// Threads between parts of the line that come close to each other.
void webBrush(Canvas canvas, Stroke stroke, double time) {
  final points = stroke.points;
  final reach = 26 + stroke.width * 5;
  final threads = <Offset>[];
  for (var i = 0; i < points.length; i += 2) {
    for (var j = math.max(i % 7, i - 420); j < i - 5; j += 7) {
      final distance = (points[i] - points[j]).distance;
      if (distance < reach) threads.addAll([points[i], points[j]]);
    }
  }
  canvas
    ..drawPoints(PointMode.lines, threads, _line(stroke.color.withValues(alpha: 0.22), 0.8))
    ..drawPath(stroke.path, _line(stroke.color, math.max(1, stroke.width * 0.2)));
}

/// A shiny pipe, lit from the top left.
void tubeBrush(Canvas canvas, Stroke stroke, double time) {
  final path = stroke.path;
  final width = stroke.width * 2.2;
  for (final (share, shade) in const [
    (1.0, -0.6),
    (0.86, -0.3),
    (0.66, 0.0),
    (0.42, 0.3),
    (0.14, 0.85)
  ]) {
    final shift = width * (1 - share) * 0.22;
    canvas.drawPath(
      path.shift(Offset(-shift, -shift)),
      _line(
        shade < 0 ? _darker(stroke.color, -shade) : _lighter(stroke.color, shade),
        width * share,
      ),
    );
  }
}

/// Leaves and flowers grow behind the finger.
void vineBrush(Canvas canvas, Stroke stroke, double time) {
  final random = stroke.random;
  final points = stroke.points;
  final width = stroke.width;
  const leaf = Color(0xFF22C55E);
  canvas.drawPath(stroke.path, _line(_darker(leaf, 0.35), math.max(1.5, width * 0.35)));
  var count = 0;
  for (var i = 4; i < points.length; i += 7) {
    final grown = Curves.easeOutBack.transform(((points.length - i) / 18).clamp(0.0, 1.0));
    final side = count.isEven ? 1.0 : -1.0;
    final size = width * (1.5 + random.nextDouble()) * grown;
    final angle = stroke.directionAt(i).direction + side * (0.8 + random.nextDouble() * 0.4);
    final shade = random.nextDouble() * 0.35;
    canvas
      ..save()
      ..translate(points[i].dx, points[i].dy)
      ..rotate(angle);
    if (count % 5 == 4) {
      canvas.translate(size * 0.9, 0);
      for (var petal = 0; petal < 5; petal++) {
        canvas.drawCircle(
          Offset.fromDirection(petal * _tau / 5, size * 0.38),
          size * 0.32,
          Paint()..color = stroke.color,
        );
      }
      canvas.drawCircle(Offset.zero, size * 0.22, Paint()..color = const Color(0xFFFDE047));
    } else {
      final blade = Path()
        ..quadraticBezierTo(size * 0.6, -size * 0.6, size * 1.4, 0)
        ..quadraticBezierTo(size * 0.6, size * 0.6, 0, 0);
      canvas
        ..drawPath(blade, Paint()..color = _darker(leaf, shade))
        ..drawLine(
          Offset.zero,
          Offset(size * 1.1, 0),
          _line(_darker(leaf, 0.5), math.max(0.5, size * 0.05)),
        );
    }
    canvas.restore();
    count++;
  }
}
