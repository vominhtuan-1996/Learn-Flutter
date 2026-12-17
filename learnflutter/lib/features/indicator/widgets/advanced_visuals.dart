import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/indicator/widgets/pull_indicator.dart';
import 'package:learnflutter/features/indicator/widgets/visual_tools.dart';

const double _turn = 2 * math.pi;

// ── Rocket ──────────────────────────────────────────────────────────────────

Widget rocketVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size(150, 116), _RocketPainter(frame));

/// Climbs onto the pad, flies past the stars while loading, and leaves when done.
class _RocketPainter extends FramePainter {
  const _RocketPainter(super.frame);

  static const int _stars = 14;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final x = size.width / 2;
    final isFlying = frame.isLoading || frame.done > 0;
    final wave = math.sin(frame.loop * _turn);

    if (isFlying) {
      final random = math.Random(4);
      for (var i = 0; i < _stars; i++) {
        final column = random.nextDouble() * size.width;
        // Whole laps per loop, so the sky has no seam.
        final laps = 1 + random.nextInt(2);
        final row = (random.nextDouble() + frame.loop * laps) % 1 * size.height;
        canvas.drawLine(
          Offset(column, row),
          Offset(column, row + 5.0 * laps),
          strokeOf(const Color(0xFF94A3B8).withValues(alpha: 0.8 * (1 - frame.done)), 1.6),
        );
      }
    }
    for (var i = 0; i < 6 && frame.done > 0; i++) {
      final side = (i - 2.5) * 16 * frame.done;
      canvas.drawCircle(
        Offset(x + side, size.height - 14 + (i.isEven ? 4 : -2)),
        4 + 13 * frame.done,
        Paint()..color = const Color(0xFFCBD5E1).withValues(alpha: 0.9 * (1 - frame.done)),
      );
    }

    // Trembles on the pad just before lift-off.
    final tremble =
        isFlying ? 0.0 : math.sin(frame.progress * 70) * 1.6 * spanOf(frame.progress, 0.75, 1);
    final y = lerpDouble(size.height + 30, size.height * 0.5, frame.progress)! -
        size.height * 1.2 * Curves.easeInCubic.transform(frame.done);
    canvas
      ..translate(x + tremble + (frame.isLoading ? wave * 3 : 0), y)
      ..rotate(frame.isLoading ? wave * 0.06 : 0);

    if (isFlying) {
      final flicker = 22 + 6 * math.sin(frame.loop * _turn * 6) + 16 * frame.done;
      _flame(canvas, flicker, 7, const Color(0xFFF97316));
      _flame(canvas, flicker * 0.6, 4, const Color(0xFFFDE047));
    }
    final fin = Paint()..color = const Color(0xFFDC2626);
    for (final side in const [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(side * 9, 4)
          ..lineTo(side * 18, 19)
          ..lineTo(side * 7, 15)
          ..close(),
        fin,
      );
    }
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, -30)
          ..quadraticBezierTo(13, -14, 9, 15)
          ..lineTo(-9, 15)
          ..quadraticBezierTo(-13, -14, 0, -30),
        Paint()..color = const Color(0xFFE2E8F0),
      )
      ..drawCircle(const Offset(0, -6), 5.5, Paint()..color = const Color(0xFF0EA5E9))
      ..drawCircle(const Offset(0, -6), 5.5, strokeOf(const Color(0xFF475569), 1.6));
  }

  void _flame(Canvas canvas, double length, double width, Color color) => canvas.drawPath(
        Path()
          ..moveTo(-width, 15)
          ..quadraticBezierTo(-width, 15 + length * 0.5, 0, 15 + length)
          ..quadraticBezierTo(width, 15 + length * 0.5, width, 15),
        Paint()..color = color,
      );
}

// ── Pac-Man ─────────────────────────────────────────────────────────────────

Widget pacManVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size(220, 50), _PacManPainter(frame));

/// Eats an endless row of dots with a ghost behind, until the ghost turns blue.
class _PacManPainter extends FramePainter {
  const _PacManPainter(super.frame);

  static const double _radius = 15;
  static const double _dotGap = 22;

  /// Dots eaten per loop. A whole number, so the row has no seam.
  static const int _bites = 4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final y = size.height / 2;
    final x = lerpDouble(-_radius, size.width * 0.48, frame.progress)!;
    final bite = frame.isLoading ? frame.loop * _bites : frame.progress * 5;
    final mouth = frame.done > 0 ? 0.0 : 0.7 * math.sin(bite * math.pi).abs();

    final dots = Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 1 - frame.done);
    final shift = frame.isLoading ? frame.loop * _bites % 1 * _dotGap : 0.0;
    for (var dot = size.width * 0.48 + _dotGap - shift; dot < size.width; dot += _dotGap) {
      if (dot > x + 4) canvas.drawCircle(Offset(dot, y), 3, dots);
    }

    _ghost(canvas, Offset(x - 62 - 30 * frame.done, y + 2 * math.sin(frame.loop * _turn * 2)));
    canvas.drawArc(
      Rect.fromCircle(center: Offset(x, y), radius: _radius),
      mouth,
      _turn - mouth * 2,
      true,
      Paint()..color = const Color(0xFFFACC15),
    );
    if (frame.done > 0) {
      drawCheck(canvas, Offset(x, y), 14, frame.done, strokeOf(const Color(0xFF713F12), 3));
    } else {
      canvas.drawCircle(Offset(x + 2, y - 8), 2, Paint()..color = const Color(0xFF422006));
    }
  }

  void _ghost(Canvas canvas, Offset center) {
    final isScared = frame.done > 0;
    final color = isScared ? const Color(0xFF2563EB) : const Color(0xFFEF4444);
    final fade = 1 - frame.done;
    final left = center.dx - 13;
    final body = Path()
      ..moveTo(left, center.dy + 13)
      ..lineTo(left, center.dy)
      ..arcToPoint(Offset(left + 26, center.dy), radius: const Radius.circular(13))
      ..lineTo(left + 26, center.dy + 13);
    for (var i = 1; i <= 6; i++) {
      body.lineTo(left + 26 - i * 26 / 6, center.dy + (i.isOdd ? 8 : 13));
    }
    canvas.drawPath(body, Paint()..color = color.withValues(alpha: fade));
    for (final side in const [-5.0, 5.0]) {
      canvas
        ..drawCircle(
          center + Offset(side, -2),
          3.6,
          Paint()..color = Colors.white.withValues(alpha: fade),
        )
        ..drawCircle(
          center + Offset(side + (isScared ? -1.4 : 1.4), -2),
          1.7,
          Paint()..color = const Color(0xFF1E293B).withValues(alpha: fade),
        );
    }
  }
}

// ── Strings ─────────────────────────────────────────────────────────────────

Widget stringsVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size(220, 86), _StringsPainter(frame));

/// Four strings bent by the finger. They ring while loading and fall silent when done.
class _StringsPainter extends FramePainter {
  const _StringsPainter(super.frame);

  static const _colors = [
    Color(0xFFF43F5E),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF6366F1),
  ];
  static const int _steps = 60;

  @override
  void paint(Canvas canvas, Size size) {
    final isRinging = frame.isLoading || frame.done > 0;
    for (final (index, color) in _colors.indexed) {
      final rest = size.height * (0.26 + index * 0.16);
      final path = Path()..moveTo(0, rest);
      for (var step = 1; step <= _steps; step++) {
        final at = step / _steps;
        final offset = isRinging ? _ringing(at, index) : _bent(at, index);
        path.lineTo(size.width * at, rest + offset);
      }
      canvas.drawPath(path, strokeOf(color.withValues(alpha: 1 - frame.done * 0.7), 2.6));
    }
    final peg = Paint()..color = const Color(0xFF64748B);
    for (final x in [0.0, size.width]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, size.height / 2), width: 5, height: 58),
          const Radius.circular(3),
        ),
        peg,
      );
    }
    if (frame.done > 0) {
      drawCheck(
        canvas,
        size.center(Offset.zero),
        34,
        frame.done,
        strokeOf(const Color(0xFF10B981), 5),
      );
    }
  }

  /// A plucked string is two straight lines, slightly rounded at the finger.
  double _bent(double at, int index) {
    final reach = 1 - (at - 0.5).abs() * 2;
    return Curves.easeOutSine.transform(reach) * frame.progress * (30 - index * 6);
  }

  /// Higher strings vibrate in more parts and faster, like real ones.
  double _ringing(double at, int index) {
    final parts = index + 1;
    final swing = math.cos(frame.loop * _turn * (index + 2));
    return math.sin(at * math.pi * parts) * swing * (15 - index * 2) * (1 - frame.done);
  }
}

// ── Lava lamp ───────────────────────────────────────────────────────────────

Widget lavaVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size.square(96), _LavaPainter(frame, Theme.of(context).colorScheme));

/// Blobs that stick together when they come close.
///
/// Blurred circles add up where they overlap; a steep alpha filter then turns the blur back into
/// a hard edge, which leaves bridges between neighbours.
class _LavaPainter extends FramePainter {
  const _LavaPainter(super.frame, this.colors);

  static const int _blobs = 5;
  static const _sharpen = ColorFilter.matrix([
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0,
    0, 0, 1, 0, 0,
    0, 0, 0, 24, -24 * 110,
  ]);

  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final blur = Paint()
      ..color = colors.primary
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    canvas.saveLayer(Offset.zero & size, Paint()..colorFilter = _sharpen);
    final gathered = Curves.easeInOut.transform(frame.done);
    canvas.drawCircle(center, lerpDouble(13 * frame.progress + 3, 24, gathered)!, blur);
    for (var i = 0; i < _blobs; i++) {
      final angle = _turn * (i / _blobs + frame.loop);
      // Each blob swims in and out at its own moment.
      final swim = frame.isLoading ? math.sin(_turn * (frame.loop * 2 + i / _blobs)) : 0.0;
      final distance = (24 * frame.progress + 9 * swim) * (1 - gathered);
      canvas.drawCircle(
        center + Offset.fromDirection(angle, distance),
        9 * spanOf(frame.progress, 0.1, 0.9) + 2,
        blur,
      );
    }
    canvas.restore();
    if (frame.done > 0) {
      drawCheck(canvas, center, 20, frame.done, strokeOf(colors.onPrimary, 3.6));
    }
  }
}

// ── DNA ─────────────────────────────────────────────────────────────────────

Widget dnaVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size(190, 84), _DnaPainter(frame));

/// A double helix grows with the pull, turns in 3D while loading and unwinds when done.
class _DnaPainter extends FramePainter {
  const _DnaPainter(super.frame);

  static const int _pairs = 15;
  static const _strands = [Color(0xFF06B6D4), Color(0xFFD946EF)];

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final balls = <(double, Offset, Color)>[];
    for (var i = 0; i < _pairs; i++) {
      final grown =
          Curves.easeOutBack.transform(spanOf(frame.progress * (_pairs + 3), i * 1.0, i + 3.0));
      if (grown <= 0) continue;
      final x = size.width * (i + 0.5) / _pairs;
      final angle = i * 0.52 * (1 - frame.done) + frame.loop * _turn * (1 - frame.done);
      final height = math.cos(angle) * 30 * grown;
      final depth = math.sin(angle);
      final ends = [Offset(x, middle - height), Offset(x, middle + height)];
      canvas.drawLine(
        ends.first,
        ends.last,
        strokeOf(const Color(0xFF94A3B8).withValues(alpha: 0.5), 1.4),
      );
      balls
        ..add((depth, ends.first, _strands.first))
        ..add((-depth, ends.last, _strands.last));
    }
    // Nearest last, bigger and brighter.
    balls.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (depth, position, color) in balls) {
      final nearness = (depth + 1) / 2;
      canvas.drawCircle(
        position,
        2.6 + 2.8 * nearness,
        Paint()..color = color.withValues(alpha: 0.4 + 0.6 * nearness),
      );
    }
  }
}

// ── Day and night ───────────────────────────────────────────────────────────

Widget dayNightVisual(BuildContext context, PullFrame frame) => LayoutBuilder(
      builder: (_, constraints) => paintVisual(
        // As wide as the list. Previews are laid out without a width limit.
        Size(constraints.hasBoundedWidth ? constraints.maxWidth : 190, 130),
        _DayNightPainter(frame),
      ),
    );

/// The sun rises with the pull, then takes turns with the moon until the data arrives.
class _DayNightPainter extends FramePainter {
  const _DayNightPainter(super.frame);

  static const _nightSky = [Color(0xFF0F172A), Color(0xFF4C1D95)];
  static const _daySky = [Color(0xFF38BDF8), Color(0xFFFDE68A)];
  static const double _orbit = 92;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    // 0 = noon. The pull covers the morning; when done, the day runs on to the next noon.
    final turn = frame.isLoading || frame.done > 0
        ? frame.loop + (frame.loop == 0 ? 0 : (1 - frame.loop) * frame.done)
        : (frame.progress - 1) * 0.3;
    final daylight = (math.cos(turn * _turn) + 1) / 2;

    canvas
      ..clipRect(area)
      ..drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              for (var i = 0; i < 2; i++) Color.lerp(_nightSky[i], _daySky[i], daylight)!,
            ],
          ).createShader(area),
      );

    final random = math.Random(8);
    final starlight = (1 - daylight * 2).clamp(0.0, 1.0);
    for (var i = 0; i < 26 && starlight > 0; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * size.width, random.nextDouble() * size.height * 0.6),
        0.6 + random.nextDouble(),
        Paint()..color = Colors.white.withValues(alpha: starlight),
      );
    }

    final pivot = Offset(size.width / 2, size.height + 4);
    final sun = pivot + Offset.fromDirection(turn * _turn - math.pi / 2, _orbit);
    final moon = pivot - Offset.fromDirection(turn * _turn - math.pi / 2, _orbit);
    _sun(canvas, sun);
    canvas
      ..drawCircle(moon, 13, Paint()..color = const Color(0xFFF1F5F9))
      ..drawCircle(moon + const Offset(-4, -3), 3, Paint()..color = const Color(0xFFCBD5E1))
      ..drawCircle(moon + const Offset(4, 4), 2.2, Paint()..color = const Color(0xFFCBD5E1));

    _hill(canvas, size, 30, 0.4, const Color(0xFF166534), daylight);
    _hill(canvas, size, 18, 2.2, const Color(0xFF22C55E), daylight);
  }

  void _sun(Canvas canvas, Offset center) {
    final rays = strokeOf(const Color(0xFFFACC15), 2.6);
    for (var i = 0; i < 10 && frame.done > 0; i++) {
      final angle = _turn * i / 10;
      canvas.drawLine(
        center + Offset.fromDirection(angle, 21),
        center + Offset.fromDirection(angle, 21 + 9 * frame.done),
        rays,
      );
    }
    canvas.drawCircle(center, 16, Paint()..color = const Color(0xFFFACC15));
  }

  void _hill(
    Canvas canvas,
    Size size,
    double height,
    double phase,
    Color color,
    double daylight,
  ) {
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 8; x += 8) {
      path.lineTo(x, size.height - height - 9 * math.sin(x / 46 + phase));
    }
    path.lineTo(size.width, size.height);
    canvas.drawPath(
      path..close(),
      Paint()..color = Color.lerp(const Color(0xFF020617), color, 0.25 + 0.75 * daylight)!,
    );
  }
}
