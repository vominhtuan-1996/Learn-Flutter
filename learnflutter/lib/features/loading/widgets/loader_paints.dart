import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';

/// One moment of a loader.
class LoaderFrame {
  const LoaderFrame({required this.t, required this.value, required this.ink});

  /// 0 to 1, over and over. Frame 1 looks like frame 0.
  final double t;

  /// How much is done, from 0 to 1. Only some loaders show it.
  final double value;

  /// A color that stands out from the page.
  final Color ink;
}

typedef LoaderPaint = void Function(Canvas canvas, Size size, LoaderFrame frame);

const _tau = math.pi * 2;
const _palette = [
  Color(0xFFF97316),
  Color(0xFFEC4899),
  Color(0xFF8B5CF6),
  Color(0xFF3B82F6),
  Color(0xFF14B8A6),
];

double _span(double t, double from, double to) => ((t - from) / (to - from)).clamp(0.0, 1.0);

Paint _stroke(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width
  ..color = color;

void _text(Canvas canvas, Offset center, String text, double size, Color color) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, center - painter.size.center(Offset.zero));
  painter.dispose();
}

/// Drops leave a blob, circle it and melt back in.
void gooeyLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final center = size.center(Offset.zero);
  final apart = math.sin(frame.t * math.pi);
  // Blurred drops overlap; sharpening the blur again turns the overlaps into necks.
  canvas.saveLayer(
    Offset.zero & size,
    Paint()
      ..imageFilter =
          ImageFilter.blur(sigmaX: s * 0.035, sigmaY: s * 0.035, tileMode: TileMode.decal)
      ..colorFilter = const ColorFilter.matrix([
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, 22, -2400, //
      ]),
  );
  final paint = Paint()..color = _palette[2];
  canvas.drawCircle(center, s * (0.2 - 0.07 * apart), paint);
  for (var i = 0; i < 5; i++) {
    final reach = s * 0.31 * Curves.easeInOut.transform(apart);
    canvas.drawCircle(
      center + Offset.fromDirection(i * _tau / 5 + frame.t * _tau, reach),
      s * 0.085,
      paint,
    );
  }
  canvas.restore();
}

/// Electrons with tails on three orbits.
void atomLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  canvas
    ..save()
    ..translate(size.width / 2, size.height / 2);
  for (var orbit = 0; orbit < 3; orbit++) {
    final color = _palette[orbit + 1];
    canvas
      ..save()
      ..rotate(orbit * math.pi / 3)
      ..drawOval(
        Rect.fromCenter(center: Offset.zero, width: s * 0.86, height: s * 0.3),
        _stroke(color.withValues(alpha: 0.25), s * 0.012),
      );
    for (var i = 14; i >= 0; i--) {
      final at = (frame.t * 2 + orbit / 3) * _tau - i * 0.07;
      canvas.drawCircle(
        Offset(math.cos(at) * s * 0.43, math.sin(at) * s * 0.15),
        s * 0.042 * (1 - i / 16),
        Paint()..color = color.withValues(alpha: 1 - i / 15),
      );
    }
    canvas.restore();
  }
  canvas
    ..drawCircle(
      Offset.zero,
      s * (0.075 + 0.012 * math.sin(frame.t * _tau * 2)),
      Paint()..color = _palette[0],
    )
    ..restore();
}

/// A comet runs along a figure of eight.
void infinityLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final center = size.center(Offset.zero);
  Offset at(double t) {
    final a = t * _tau;
    final k = s * 0.44 / (1 + math.sin(a) * math.sin(a));
    return center + Offset(k * math.cos(a), k * math.sin(a) * math.cos(a) * 1.25);
  }

  final track = Path()..moveTo(at(0).dx, at(0).dy);
  for (var i = 1; i <= 80; i++) {
    track.lineTo(at(i / 80).dx, at(i / 80).dy);
  }
  canvas.drawPath(track..close(), _stroke(frame.ink.withValues(alpha: 0.12), s * 0.06));
  const steps = 44;
  for (var i = steps; i > 0; i--) {
    final head = frame.t - i * 0.008;
    final color = Color.lerp(_palette[1], _palette[3], i / steps)!;
    canvas.drawLine(
      at(head),
      at(head + 0.008),
      _stroke(color.withValues(alpha: 1 - i / (steps + 1)), s * 0.06 * (1 - i / steps * 0.6)),
    );
  }
}

/// A circle becomes a triangle, a square and a star.
void morphLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  double polygon(double angle, int sides) {
    final part = _tau / sides;
    return math.cos(math.pi / sides) / math.cos((angle % part) - part / 2);
  }

  final shapes = <double Function(double)>[
    (_) => 0.8,
    (angle) => polygon(angle, 3) * 1.15,
    (angle) => polygon(angle, 4),
    (angle) => 0.5 + 0.5 * math.pow((1 + math.cos(angle * 5)) / 2, 1.6),
  ];
  final stage = frame.t * shapes.length;
  final from = stage.floor() % shapes.length;
  final to = (from + 1) % shapes.length;
  final mix = Curves.easeInOutCubic.transform(_span(stage % 1, 0.3, 1));
  final shape = Path();
  for (var i = 0; i < 180; i++) {
    final angle = i * _tau / 180;
    final r = s * 0.4 * lerpDouble(shapes[from](angle), shapes[to](angle), mix)!;
    final point = Offset.fromDirection(angle - math.pi / 2, r);
    i == 0 ? shape.moveTo(point.dx, point.dy) : shape.lineTo(point.dx, point.dy);
  }
  shape.close();
  final color = Color.lerp(_palette[from], _palette[to], mix)!;
  canvas
    ..save()
    ..translate(size.width / 2, size.height / 2)
    ..rotate(frame.t * _tau)
    ..drawPath(shape, Paint()..color = color.withValues(alpha: 0.18))
    ..drawPath(shape, _stroke(color, s * 0.045))
    ..restore();
}

/// Newton's cradle.
void cradleLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final radius = s * 0.065;
  final length = s * 0.5;
  final top = size.height / 2 - s * 0.32;
  final left = size.width / 2 - radius * 4;
  final swing = math.sin(frame.t * _tau * 2);
  canvas.drawLine(
    Offset(left - radius * 2, top),
    Offset(left + radius * 10, top),
    _stroke(frame.ink, s * 0.03),
  );
  for (var i = 0; i < 5; i++) {
    final angle = switch (i) {
      0 => math.max(0.0, swing) * 0.36,
      4 => math.min(0.0, swing) * 0.36,
      _ => 0.0,
    };
    final anchor = Offset(left + i * radius * 2, top);
    final ball = anchor + Offset(-math.sin(angle), math.cos(angle)) * length;
    canvas
      ..drawLine(anchor, ball, _stroke(frame.ink.withValues(alpha: 0.35), s * 0.01))
      ..drawCircle(
        ball,
        radius,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: [Color.lerp(_palette[i], Colors.white, 0.6)!, _palette[i]],
          ).createShader(Rect.fromCircle(center: ball, radius: radius)),
      );
  }
}

/// Sand runs down, then the glass turns over.
void hourglassLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final (w, h) = (s * 0.26, s * 0.36);
  final run = _span(frame.t, 0.02, 0.78);
  final turn = Curves.easeInOutBack.transform(_span(frame.t, 0.8, 1));
  canvas
    ..save()
    ..translate(size.width / 2, size.height / 2)
    ..rotate(turn * math.pi);
  final glass = Path()
    ..moveTo(-w, -h)
    ..lineTo(w, -h)
    ..cubicTo(w, -h * 0.4, s * 0.02, -h * 0.2, s * 0.02, 0)
    ..cubicTo(s * 0.02, h * 0.2, w, h * 0.4, w, h)
    ..lineTo(-w, h)
    ..cubicTo(-w, h * 0.4, -s * 0.02, h * 0.2, -s * 0.02, 0)
    ..cubicTo(-s * 0.02, -h * 0.2, -w, -h * 0.4, -w, -h)
    ..close();
  final sand = Paint()..color = const Color(0xFFF59E0B);
  // The glass is narrow at the neck, so the level falls faster towards the end.
  final top = h * 0.72 * math.sqrt(1 - run);
  final bottom = h * (1 - math.sqrt(1 - run));
  final pile = h - math.min(bottom, h * 0.72);
  canvas
    ..drawPath(glass, Paint()..color = frame.ink.withValues(alpha: 0.07))
    ..save()
    ..clipPath(glass)
    ..drawRect(Rect.fromLTRB(-w, -top, w, 0), sand)
    ..drawPath(
      Path()
        ..moveTo(-w, h)
        ..lineTo(-w, pile + h * 0.06)
        ..quadraticBezierTo(0, pile - h * 0.1 * math.sin(run * math.pi), w, pile + h * 0.06)
        ..lineTo(w, h)
        ..close(),
      sand,
    );
  if (run > 0 && run < 1) {
    canvas.drawLine(Offset.zero, Offset(0, h), _stroke(sand.color, s * 0.014));
  }
  canvas
    ..restore()
    ..drawPath(glass, _stroke(frame.ink, s * 0.022))
    ..drawLine(Offset(-w * 1.15, -h), Offset(w * 1.15, -h), _stroke(frame.ink, s * 0.05))
    ..drawLine(Offset(-w * 1.15, h), Offset(w * 1.15, h), _stroke(frame.ink, s * 0.05))
    ..restore();
}

/// A wave runs through a field of cubes.
void cubesLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  const count = 4;
  final (w, d) = (s * 0.105, s * 0.06);
  final center = Offset(size.width / 2, size.height / 2 - d * (count - 1) + s * 0.06);
  for (var row = 0; row < count; row++) {
    for (var column = 0; column < count; column++) {
      final lift = math.max(0.0, math.sin(frame.t * _tau * 2 - (row + column) * 0.75)) * s * 0.15;
      final top = center + Offset((column - row) * w, (column + row) * d - lift);
      final color = Color.lerp(_palette[3], _palette[1], lift / (s * 0.15))!;
      final height = s * 0.1 + lift;
      final right = top + Offset(w, d);
      final front = top + Offset(0, d * 2);
      final left = top + Offset(-w, d);
      final down = Offset(0, height);
      canvas
        ..drawPath(
          Path()..addPolygon([top, right, front, left], true),
          Paint()..color = Color.lerp(color, Colors.white, 0.35)!,
        )
        ..drawPath(
          Path()..addPolygon([left, front, front + down, left + down], true),
          Paint()..color = color,
        )
        ..drawPath(
          Path()..addPolygon([front, right, right + down, front + down], true),
          Paint()..color = Color.lerp(color, Colors.black, 0.35)!,
        );
    }
  }
}

/// A spiral galaxy, seen from the side. The inner stars turn faster.
void galaxyLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final center = size.center(Offset.zero);
  final random = math.Random(9);
  canvas.drawCircle(
    center,
    s * 0.12,
    Paint()
      ..color = const Color(0xAAFBBF24)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.05),
  );
  for (var i = 0; i < 320; i++) {
    final share = math.sqrt(random.nextDouble());
    // Whole turns only, so that the loop closes.
    final turns = share < 0.4 ? 3 : (share < 0.7 ? 2 : 1);
    final arm = i % 3 * _tau / 3;
    final angle = arm + share * 4.2 + random.nextDouble() * 0.7 - frame.t * _tau * turns;
    final r = s * 0.46 * share;
    final point = Offset(math.cos(angle) * r, math.sin(angle) * r * 0.5);
    const tilt = -0.35;
    canvas.drawCircle(
      center +
          Offset(
            point.dx * math.cos(tilt) - point.dy * math.sin(tilt),
            point.dx * math.sin(tilt) + point.dy * math.cos(tilt),
          ),
      s * (0.005 + random.nextDouble() * 0.008) * (1 + math.sin(angle) * 0.4),
      Paint()
        ..color = Color.lerp(_palette[0], _palette[2], share)!
            .withValues(alpha: 0.65 + 0.35 * math.sin(angle)),
    );
  }
}

/// A ball fills up with water.
void liquidProgress(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final center = size.center(Offset.zero);
  final ball = Path()..addOval(Rect.fromCircle(center: center, radius: s * 0.4));
  final label = '${(frame.value * 100).round()}%';
  _text(canvas, center, label, s * 0.17, _palette[3]);
  canvas
    ..save()
    ..clipPath(ball);
  // Flat when empty or full.
  final height = s * 0.035 * math.sin(frame.value.clamp(0.0, 1.0) * math.pi);
  final level = center.dy + s * 0.4 - s * 0.8 * frame.value;
  late Path water;
  for (final (phase, alpha) in const [(0.0, 0.4), (2.4, 1.0)]) {
    water = Path()..moveTo(center.dx - s * 0.4, size.height);
    for (var x = -s * 0.4; x <= s * 0.42; x += s * 0.02) {
      water.lineTo(
          center.dx + x, level + height * math.sin(x / s * 9 + frame.t * _tau * 2 + phase));
    }
    water
      ..lineTo(center.dx + s * 0.42, size.height)
      ..close();
    canvas.drawPath(water, Paint()..color = _palette[3].withValues(alpha: alpha));
  }
  // Under water the number is white.
  canvas.clipPath(water);
  _text(canvas, center, label, s * 0.17, Colors.white);
  canvas
    ..restore()
    ..drawPath(ball, _stroke(_palette[3], s * 0.025));
}

/// A button closes into a ring, the ring fills up, and opens as a check mark.
void buttonProgress(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final center = size.center(Offset.zero);
  final close = Curves.easeInOut.transform(_span(frame.value, 0, 0.12));
  final fill = _span(frame.value, 0.12, 0.88);
  final done = Curves.easeOutBack.transform(_span(frame.value, 0.88, 1));
  const green = Color(0xFF16A34A);
  final height = s * 0.28;
  final body = RRect.fromRectAndRadius(
    Rect.fromCenter(center: center, width: lerpDouble(s * 0.86, height, close)!, height: height),
    Radius.circular(height / 2),
  );
  canvas
    ..drawRRect(body, Paint()..color = _palette[3].withValues(alpha: 1 - close * 0.85))
    ..drawCircle(center, math.max(0, height / 2 * done), Paint()..color = green);
  if (close < 0.5) {
    _text(canvas, center, 'Tải xuống', s * 0.1, Colors.white.withValues(alpha: 1 - close * 2));
  }
  if (close == 1 && done <= 0) {
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: height / 2),
      -math.pi / 2,
      fill * _tau,
      false,
      _stroke(_palette[3], s * 0.03),
    );
    _text(canvas, center, '${(fill * 100).round()}', s * 0.09, _palette[3]);
  }
  if (done > 0) {
    final r = height * 0.24;
    final check = Path()
      ..moveTo(center.dx - r, center.dy)
      ..lineTo(center.dx - r * 0.25, center.dy + r * 0.7)
      ..lineTo(center.dx + r, center.dy - r * 0.7);
    final metric = check.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * done.clamp(0.0, 1.0)),
      _stroke(Colors.white, s * 0.028),
    );
  }
}

/// Beads of a ring light up and jump.
void beadsProgress(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final center = size.center(Offset.zero);
  const count = 40;
  final lit = frame.value * count;
  for (var i = 0; i < count; i++) {
    final on = (lit - i).clamp(0.0, 1.0);
    final isHead = lit - i > 0 && lit - i < 3 && frame.value < 1;
    final wave = on * 0.012 * math.sin(frame.t * _tau * 3 - i * 0.5);
    canvas.drawCircle(
      center + Offset.fromDirection(i * _tau / count - math.pi / 2, s * (0.38 + wave)),
      s * (0.012 + on * 0.01 + (isHead ? 0.008 : 0)),
      Paint()
        ..color = Color.lerp(
          frame.ink.withValues(alpha: 0.15),
          HSVColor.fromAHSV(1, (190 + i * 4) % 360, 0.75, 0.95).toColor(),
          on,
        )!,
    );
  }
  _text(canvas, center, '${(frame.value * 100).round()}', s * 0.22, frame.ink);
}

/// Draws [paint] as large as fits.
class LoaderView extends StatelessWidget {
  const LoaderView({super.key, required this.paint, required this.loop, this.value});

  final LoaderPaint paint;
  final Animation<double> loop;

  /// By default it follows [loop], to show what it looks like.
  final Animation<double>? value;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _LoaderPainter(
            paintLoader: paint,
            loop: loop,
            value: value ?? loop,
            ink: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      );
}

class _LoaderPainter extends CustomPainter {
  _LoaderPainter({
    required this.paintLoader,
    required this.loop,
    required this.value,
    required this.ink,
  }) : super(repaint: Listenable.merge([loop, value]));

  final LoaderPaint paintLoader;
  final Animation<double> loop;
  final Animation<double> value;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    paintLoader(canvas, size, LoaderFrame(t: loop.value, value: value.value, ink: ink));
  }

  @override
  bool shouldRepaint(_LoaderPainter old) =>
      old.paintLoader != paintLoader || old.loop != loop || old.value != value || old.ink != ink;
}
