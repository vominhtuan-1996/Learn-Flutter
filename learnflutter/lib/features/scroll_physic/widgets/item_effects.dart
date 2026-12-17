import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';

/// Where one item is right now, and how the list around it moves.
class ItemFrame {
  const ItemFrame({
    required this.index,
    required this.top,
    required this.extent,
    required this.width,
    required this.viewport,
    this.pixels = 0,
    this.velocity = 0,
    this.overscroll = 0,
    this.touch = 0.5,
  });

  final int index;

  /// Distance from the top of the viewport to the top of the item, before any effect.
  final double top;
  final double extent;
  final double width;
  final double viewport;
  final double pixels;

  /// Speed from -1 to 1, where 1 is a hard fling towards the end.
  final double velocity;
  final double overscroll;

  /// Height of the finger as a share of the viewport.
  final double touch;

  double get center => top + extent / 2;

  /// -1 = centered on the top edge, 0 = in the middle, 1 = centered on the bottom edge.
  double get position => (center / viewport) * 2 - 1;
}

typedef ItemEffect = Widget Function(ItemFrame frame, Widget child);

Matrix4 _perspective() => Matrix4.identity()..setEntry(3, 2, 0.0012);

Widget _transform(Matrix4 matrix, Widget child, [Alignment alignment = Alignment.center]) =>
    Transform(alignment: alignment, transform: matrix, child: child);

/// Leans and stretches with the speed, then wobbles back as it slows down.
Widget jellyEffect(ItemFrame frame, Widget child) {
  final speed = frame.velocity;
  return _transform(
    Matrix4.identity()
      ..setEntry(1, 0, speed * 0.16)
      ..multiply(Matrix4.diagonal3Values(1 - speed.abs() * 0.1, 1 + speed.abs() * 0.22, 1)),
    child,
  );
}

/// The list is wrapped around a drum.
Widget wheelEffect(ItemFrame frame, Widget child) {
  const maxAngle = 1.25;
  final angle = (frame.position * maxAngle).clamp(-math.pi / 2, math.pi / 2);
  final radius = frame.viewport / 2 / maxAngle;
  // From its flat place to its place on the drum, as seen from the front.
  final shift = radius * math.sin(angle) - frame.position * frame.viewport / 2;
  return Opacity(
    opacity: math.cos(angle).clamp(0.0, 1.0),
    child: _transform(
      _perspective()
        ..multiply(Matrix4.translationValues(0, shift, radius * (1 - math.cos(angle))))
        ..multiply(Matrix4.rotationX(angle)),
      child,
    ),
  );
}

/// Items stop at the top and the next ones slide over them.
Widget stackEffect(ItemFrame frame, Widget child) {
  final covered = (-frame.top / frame.extent).clamp(0.0, 1.0);
  if (covered == 0) return child;
  return _transform(
    Matrix4.translationValues(0, -frame.top, 0)
      ..multiply(Matrix4.diagonal3Values(1 - covered * 0.14, 1 - covered * 0.14, 1)),
    Opacity(opacity: 1 - covered * 0.7, child: child),
    Alignment.topCenter,
  );
}

/// A wave runs sideways through the list as it scrolls.
Widget waveEffect(ItemFrame frame, Widget child) => Transform.translate(
      offset: Offset(math.sin(frame.top / 110 + frame.pixels / 260) * frame.width * 0.09, 0),
      child: child,
    );

/// Items stand up one after another as they come in from below.
Widget dominoEffect(ItemFrame frame, Widget child) {
  final risen = ((frame.viewport - frame.top) / (frame.extent * 1.6)).clamp(0.0, 1.0);
  if (risen == 1) return child;
  final eased = Curves.easeOutCubic.transform(risen);
  return Opacity(
    opacity: eased,
    child: _transform(
      _perspective()..multiply(Matrix4.rotationX(-(1 - eased) * 1.45)),
      child,
      Alignment.topCenter,
    ),
  );
}

/// The middle of the screen is a magnifying glass.
Widget lensEffect(ItemFrame frame, Widget child) => Transform.scale(
      scale: 0.68 + 0.36 * math.exp(-5 * frame.position * frame.position),
      child: child,
    );

/// Smears along the direction of travel, like a photo of something fast.
Widget smearEffect(ItemFrame frame, Widget child) {
  final speed = frame.velocity.abs();
  if (speed < 0.03) return child;
  return ImageFiltered(
    imageFilter: ImageFilter.blur(sigmaY: speed * 14, tileMode: TileMode.decal),
    child: Transform.scale(scaleY: 1 + speed * 0.25, child: child),
  );
}

/// Items hang on springs: those far from the finger follow later, as in iMessage.
Widget messageEffect(ItemFrame frame, Widget child) {
  final distance = (frame.center / frame.viewport - frame.touch).abs().clamp(0.0, 1.0);
  // Past the ends the gaps open up, more so the further away from the edge.
  final spread = frame.overscroll < 0
      ? -frame.overscroll * (frame.top / frame.viewport).clamp(0.0, 1.0)
      : -frame.overscroll * (1 - frame.center / frame.viewport).clamp(0.0, 1.0);
  return Transform.translate(
    offset: Offset(0, frame.velocity * distance * 80 + spread * 0.5),
    child: child,
  );
}

/// Items near the top are twisted and swallowed.
Widget blackHoleEffect(ItemFrame frame, Widget child) {
  final near = 1 - (frame.center / (frame.extent * 2)).clamp(0.0, 1.0);
  if (near == 0) return child;
  final eased = Curves.easeIn.transform(near);
  return _transform(
    Matrix4.translationValues(0, -frame.center * eased * 0.5, 0)
      ..multiply(Matrix4.rotationZ(eased * 4))
      ..multiply(Matrix4.diagonal3Values(1 - eased, 1 - eased, 1)),
    child,
  );
}

/// Items climb a spiral staircase around the middle of the screen.
Widget helixEffect(ItemFrame frame, Widget child) {
  final angle = frame.top / frame.extent * 0.9;
  final nearness = (math.cos(angle) + 1) / 2;
  final scale = lerpDouble(0.5, 0.92, nearness)!;
  return Opacity(
    opacity: lerpDouble(0.35, 1, nearness)!,
    child: _transform(
      Matrix4.translationValues(math.sin(angle) * frame.width * 0.24, 0, 0)
        ..multiply(_perspective())
        ..multiply(Matrix4.rotationY(math.sin(angle) * 0.8))
        ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
      child,
    ),
  );
}
