import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// How a character appears in its cell.
enum OtpEntry { pop, slide, flip, drop, blur, spin, fade, none }

/// What the cells do while the code is being checked.
enum OtpVerifyEffect { pulse, wave, scan }

enum OtpSuccessEffect { pop, wave, flip, sparks }

enum OtpErrorEffect { shake, scatter, glitch }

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

// Every pose is at rest at t = 0 and t = 1, so an effect never leaves a cell out of place.

OtpPose verifyPose(OtpVerifyEffect effect, int index, int count, double t) {
  final own = _arc(_turnOf(index, count, t));
  return switch (effect) {
    OtpVerifyEffect.pulse => OtpPose(opacity: 1 - 0.5 * _arc(t)),
    OtpVerifyEffect.wave => OtpPose(offset: Offset(0, -8 * own)),
    OtpVerifyEffect.scan => OtpPose(light: own),
  };
}

OtpPose successPose(OtpSuccessEffect effect, int index, int count, double t) {
  final own = _turnOf(index, count, t);
  return switch (effect) {
    OtpSuccessEffect.pop || OtpSuccessEffect.sparks => OtpPose(scale: 1 + 0.12 * _arc(t)),
    OtpSuccessEffect.wave =>
      OtpPose(offset: Offset(0, -14 * _arc(own)), scale: 1 + 0.1 * _arc(own)),
    OtpSuccessEffect.flip => OtpPose(flip: 2 * math.pi * Curves.easeInOut.transform(own % 1)),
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
  OtpSparksPainter({required this.progress, required this.color, required this.isActive})
      : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (!isActive || t == 0 || t == 1) return;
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
  bool shouldRepaint(OtpSparksPainter old) =>
      old.progress != progress || old.color != color || old.isActive != isActive;
}
