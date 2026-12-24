import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// How a character appears in its cell.
enum OtpEntry { pop, slide, flip, drop, blur, spin, scramble, fade, none }

/// What the cells do while the code is being checked.
enum OtpVerifyEffect { pulse, wave, scan, orbit }

enum OtpSuccessEffect { pop, wave, flip, sparks, merge }

enum OtpErrorEffect { shake, scatter, glitch, fall }

/// Where and how a cell is at one moment of an effect.
@immutable
class OtpPose {
  const OtpPose({
    this.offset = Offset.zero,
    this.scale = 1,
    this.turn = 0,
    this.flip = 0,
    this.opacity = 1,
    this.light = 0,
    this.orbit,
  });

  final Offset offset;
  final double scale;

  /// Around the middle of the cell, in radians.
  final double turn;

  /// Around its upright axis, in radians.
  final double flip;
  final double opacity;

  /// How brightly the accent color shines on it, 0 to 1.
  final double light;

  /// How far a light has run around its edge, in full rounds. Null for no light.
  final double? orbit;

  Matrix4 get matrix => Matrix4.identity()
    ..setEntry(3, 2, 0.002) // Perspective.
    ..translateByDouble(offset.dx, offset.dy, 0, 1)
    ..rotateY(flip)
    ..rotateZ(turn)
    ..scaleByDouble(scale, scale, 1, 1);
}

/// 0, up to 1, back to 0.
double _arc(double t) => math.sin(t * math.pi);

/// [t] for one cell of [count], if they take turns from left to right.
double _turnOf(int index, int count, double t) {
  final start = count > 1 ? 0.6 * index / (count - 1) : 0.0;
  return ((t - start) / 0.4).clamp(0.0, 1.0);
}

/// How close the cells are to the middle in [OtpSuccessEffect.merge]: 0 apart, 1 together.
double _gathered(double t) =>
    Curves.easeInOut.transform((math.min(t, 1 - t) / 0.28).clamp(0.0, 1.0));

// Every pose is at rest at t = 0 and t = 1, so an effect never leaves a cell out of place.

OtpPose verifyPose(OtpVerifyEffect effect, int index, int count, double t) {
  final own = _arc(_turnOf(index, count, t));
  return switch (effect) {
    OtpVerifyEffect.pulse => OtpPose(opacity: 1 - 0.5 * _arc(t)),
    OtpVerifyEffect.wave => OtpPose(offset: Offset(0, -8 * own)),
    OtpVerifyEffect.scan => OtpPose(light: own),
    OtpVerifyEffect.orbit => OtpPose(orbit: t - index / count),
  };
}

OtpPose successPose(OtpSuccessEffect effect, int index, int count, double t) {
  final own = _turnOf(index, count, t);
  return switch (effect) {
    OtpSuccessEffect.pop || OtpSuccessEffect.sparks => OtpPose(scale: 1 + 0.12 * _arc(t)),
    OtpSuccessEffect.wave =>
      OtpPose(offset: Offset(0, -14 * _arc(own)), scale: 1 + 0.1 * _arc(own)),
    OtpSuccessEffect.flip => OtpPose(flip: 2 * math.pi * Curves.easeInOut.transform(own % 1)),
    // 56 is a cell and its gap. They have faded by the time a group dash would put them off.
    OtpSuccessEffect.merge => OtpPose(
        offset: Offset(((count - 1) / 2 - index) * 56 * _gathered(t), 0),
        scale: 1 - 0.4 * _gathered(t),
        opacity: 1 - _gathered(t),
      ),
  };
}

OtpPose errorPose(OtpErrorEffect effect, int index, int count, double t) {
  switch (effect) {
    case OtpErrorEffect.shake:
      return OtpPose(offset: Offset(math.sin(t * math.pi * 6) * 10 * (1 - t), 0));
    case OtpErrorEffect.scatter:
      final random = math.Random(index * 7 + 1);
      final direction = random.nextDouble() * 2 * math.pi;
      return OtpPose(
        offset: Offset.fromDirection(direction, 18 * _arc(t)),
        turn: (random.nextDouble() - 0.5) * 1.2 * _arc(t),
      );
    case OtpErrorEffect.glitch:
      if (t == 0 || t == 1) return const OtpPose();
      // Jumps from place to place instead of moving there.
      final random = math.Random((t * 14).floor() * 31 + index);
      final reach = 12 * (1 - t);
      return OtpPose(
        offset:
            Offset((random.nextDouble() - 0.5) * 2 * reach, (random.nextDouble() - 0.5) * reach),
        opacity: 1 - 0.5 * random.nextDouble() * (1 - t),
      );
    case OtpErrorEffect.fall:
      if (t >= 0.7) {
        final back = (t - 0.7) / 0.3;
        return OtpPose(scale: 0.8 + 0.2 * back, opacity: back.clamp(0.0, 1.0));
      }
      final fallen = ((t - 0.15 * index / count) / 0.5).clamp(0.0, 1.0);
      return OtpPose(
        offset: Offset(0, 70 * fallen * fallen),
        turn: (index.isEven ? 0.6 : -0.6) * fallen,
        opacity: 1 - fallen,
      );
  }
}

/// Moves a character in and, backwards, out.
Widget otpEntryTransition(OtpEntry entry, Widget child, Animation<double> animation) {
  Animation<double> curved(Curve curve) => animation.drive(CurveTween(curve: curve));
  Widget faded(Widget child) => FadeTransition(opacity: animation, child: child);
  return switch (entry) {
    OtpEntry.none => child,
    OtpEntry.fade => faded(child),
    OtpEntry.pop => ScaleTransition(scale: curved(Curves.easeOutBack), child: child),
    OtpEntry.spin => faded(RotationTransition(turns: curved(Curves.easeOut), child: child)),
    OtpEntry.scramble => faded(
        AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (_, child) {
            // The cursor and the dot of a hidden code have nothing to decode.
            if (child is! Text || child.data == '•' || (child.data ?? '').isEmpty) return child!;
            if (animation.value == 1) return child;
            final seed = (animation.value * 8).floor() * 31 + child.data!.codeUnitAt(0);
            return Text('${math.Random(seed).nextInt(10)}', style: child.style);
          },
        ),
      ),
    OtpEntry.slide => faded(
        SlideTransition(
          position:
              curved(Curves.easeOut).drive(Tween(begin: const Offset(0, 0.8), end: Offset.zero)),
          child: child,
        ),
      ),
    OtpEntry.drop => faded(
        SlideTransition(
          position:
              curved(Curves.bounceOut).drive(Tween(begin: const Offset(0, -1.6), end: Offset.zero)),
          child: child,
        ),
      ),
    OtpEntry.flip => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (_, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.006)
            ..rotateX((1 - animation.value) * math.pi / 2),
          child: child,
        ),
      ),
    OtpEntry.blur => faded(
        AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (_, child) {
            final sigma = (1 - animation.value) * 8;
            return ImageFiltered(
              enabled: sigma > 0,
              imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
              child: child,
            );
          },
        ),
      ),
  };
}

/// Sparks fly from the cells. Nothing is left at the end of [progress].
class OtpSparksPainter extends CustomPainter {
  OtpSparksPainter({required this.progress, required this.color}) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t == 0 || t == 1) return;
    final random = math.Random(5);
    final hue = HSLColor.fromColor(color);
    for (var i = 0; i < 48; i++) {
      final from = Offset(size.width * random.nextDouble(), size.height / 2);
      final direction = -math.pi * (0.1 + 0.8 * random.nextDouble()); // Upward.
      final speed = 50 + 90 * random.nextDouble();
      final at = from + Offset.fromDirection(direction, speed * t) + Offset(0, 90 * t * t);
      final paint = Paint()
        ..color = hue
            .withHue((hue.hue + random.nextInt(4) * 60) % 360)
            .toColor()
            .withValues(alpha: 1 - t);
      canvas.drawCircle(at, 1.5 + 2.5 * random.nextDouble() * (1 - t), paint);
    }
  }

  @override
  bool shouldRepaint(OtpSparksPainter old) => old.progress != progress || old.color != color;
}

/// The check mark that the cells of [OtpSuccessEffect.merge] turn into for a while.
class OtpCheckPainter extends CustomPainter {
  OtpCheckPainter({required this.progress, required this.color}) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final shown = _gathered(t);
    if (shown == 0) return;
    final radius = math.min(size.height / 2, 28.0) * shown;
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, radius, Paint()..color = color.withValues(alpha: shown));
    final mark = Path()
      ..moveTo(center.dx - radius * 0.42, center.dy + radius * 0.02)
      ..lineTo(center.dx - radius * 0.1, center.dy + radius * 0.34)
      ..lineTo(center.dx + radius * 0.44, center.dy - radius * 0.28);
    final metric = mark.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * ((t - 0.25) / 0.25).clamp(0.0, 1.0)),
      Paint()
        ..color = Colors.white.withValues(alpha: shown)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(OtpCheckPainter old) => old.progress != progress || old.color != color;
}

/// A light with a tail on the edge of a cell, at [turn] rounds.
class OtpOrbitPainter extends CustomPainter {
  const OtpOrbitPainter({required this.turn, required this.color, required this.shape});

  final double turn;
  final Color color;
  final Decoration shape;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(
      shape.getClipPath(rect.deflate(1), TextDirection.ltr),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = SweepGradient(
          colors: [color.withValues(alpha: 0), color],
          stops: const [0.4, 1],
          transform: GradientRotation(turn * 2 * math.pi),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(OtpOrbitPainter old) =>
      old.turn != turn || old.color != color || old.shape != shape;
}

/// A ring that grows out of a cell and fades. Nothing is left at the end of [progress].
class OtpRipplePainter extends CustomPainter {
  OtpRipplePainter({required this.progress, required this.color, required this.shape})
      : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final Decoration shape;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t == 0 || t == 1) return;
    canvas.drawPath(
      shape.getClipPath(
        (Offset.zero & size).inflate(16 * Curves.easeOut.transform(t)),
        TextDirection.ltr,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - t)
        ..color = color.withValues(alpha: 0.7 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(OtpRipplePainter old) =>
      old.progress != progress || old.color != color || old.shape != shape;
}
