import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The part of [size] that already shows the content at [progress]. Its pieces do not overlap.
typedef RevealShape = Path Function(Size size, double progress, Offset origin);

/// A circle opens from the finger.
Path circleReveal(Size size, double progress, Offset origin) {
  final reach = Offset(
    math.max(origin.dx, size.width - origin.dx),
    math.max(origin.dy, size.height - origin.dy),
  ).distance;
  return Path()..addOval(Rect.fromCircle(center: origin, radius: reach * progress));
}

/// Tiles turn over one by one, in no order.
Path mosaicReveal(Size size, double progress, Offset origin) {
  const columns = 9;
  final side = size.width / columns;
  final random = math.Random(3);
  final path = Path();
  for (var y = 0.0; y < size.height; y += side) {
    for (var column = 0; column < columns; column++) {
      final start = random.nextDouble() * 0.6;
      final open = ((progress - start) / 0.4).clamp(0.0, 1.0);
      if (open > 0) {
        path.addRect(
          Rect.fromCenter(
            center: Offset((column + 0.5) * side, y + side / 2),
            width: side * open,
            height: side * open,
          ),
        );
      }
    }
  }
  return path;
}

/// The skeleton runs down in drips of different speeds.
Path meltReveal(Size size, double progress, Offset origin) {
  const columns = 26;
  final width = size.width / columns;
  final random = math.Random(11);
  final path = Path();
  var delay = 0.2;
  for (var i = 0; i < columns; i++) {
    // Neighbors start at about the same time.
    delay = (delay + (random.nextDouble() - 0.5) * 0.22).clamp(0.0, 0.45);
    final fall = Curves.easeIn.transform(((progress - delay) / 0.55).clamp(0.0, 1.0));
    path.addRect(Rect.fromLTWH(i * width, 0, width, size.height * fall));
  }
  return path;
}

/// Swaps [skeleton] for [content] of the same size, along the edge of [shape].
class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.progress,
    required this.shape,
    required this.skeleton,
    required this.content,
    this.origin,
  });

  final Animation<double> progress;
  final RevealShape shape;

  /// Where it starts, for shapes that have a start. By default the middle.
  final Offset? origin;
  final Widget skeleton;
  final Widget content;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: progress,
        builder: (_, __) {
          if (progress.value == 0) return skeleton;
          if (progress.value == 1) return content;
          _RevealClipper clipper({required bool isInverse}) => _RevealClipper(
                shape: shape,
                progress: progress.value,
                origin: origin,
                isInverse: isInverse,
              );
          return Stack(
            children: [
              ClipPath(clipper: clipper(isInverse: false), child: content),
              ClipPath(clipper: clipper(isInverse: true), child: skeleton),
            ],
          );
        },
      );
}

class _RevealClipper extends CustomClipper<Path> {
  const _RevealClipper({
    required this.shape,
    required this.progress,
    required this.origin,
    required this.isInverse,
  });

  final RevealShape shape;
  final double progress;
  final Offset? origin;
  final bool isInverse;

  @override
  Path getClip(Size size) {
    final open = shape(size, progress, origin ?? size.center(Offset.zero));
    if (!isInverse) return open;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addPath(open, Offset.zero);
  }

  @override
  bool shouldReclip(_RevealClipper old) =>
      old.progress != progress || old.shape != shape || old.origin != origin;
}
