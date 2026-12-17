import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/shimmer_utils/shimmer_utils.dart';

/// One moment of a shimmer effect.
class ShimmerFrame {
  const ShimmerFrame({
    required this.t,
    required this.base,
    required this.highlight,
    this.touch,
  });

  /// 0 to 1, over and over. Frame 1 looks like frame 0.
  final double t;
  final Color base;
  final Color highlight;

  /// Where the finger is, or was last.
  final Offset? touch;
}

/// Paints light over a skeleton. It only leaves color where the skeleton is.
typedef ShimmerPaint = void Function(Canvas canvas, Size size, ShimmerFrame frame);

/// A paint that only covers what has been painted already.
Paint _brush([Color color = Colors.white]) => Paint()
  ..blendMode = BlendMode.srcATop
  ..color = color;

void _fill(Canvas canvas, Size size, Gradient gradient, [Rect? area]) => canvas.drawRect(
      Offset.zero & size,
      _brush()..shader = gradient.createShader(area ?? Offset.zero & size),
    );

/// 0 to 1 and back, softly.
double _breath(double t) => (1 - math.cos(t * math.pi * 2)) / 2;

void sweepShimmer(Canvas canvas, Size size, ShimmerFrame frame) => _fill(
      canvas,
      size,
      LinearGradient(
        begin: const Alignment(-1, -0.2),
        end: const Alignment(1, 0.2),
        colors: [frame.base, frame.highlight, frame.base],
        stops: const [0.1, 0.25, 0.4],
        // Twice per loop.
        transform: SlidingGradientTransform(slidePercent: (frame.t * 2 % 1) * 1.6 - 0.5),
      ),
    );

void pulseShimmer(Canvas canvas, Size size, ShimmerFrame frame) => canvas.drawRect(
      Offset.zero & size,
      _brush(Color.lerp(frame.base, frame.highlight, _breath(frame.t * 2) * 0.65)!),
    );

/// Northern lights drift across.
void auroraShimmer(Canvas canvas, Size size, ShimmerFrame frame) {
  _fill(
    canvas,
    size,
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      tileMode: TileMode.repeated,
      colors: const [
        Color(0xFF22D3EE),
        Color(0xFF818CF8),
        Color(0xFFF472B6),
        Color(0xFF34D399),
        Color(0xFF22D3EE),
      ],
      transform: _AlongDiagonal(frame.t),
    ),
  );
  canvas.drawRect(
    Offset.zero & size,
    _brush(frame.base.withValues(alpha: 0.2 + 0.25 * _breath(frame.t))),
  );
}

/// Moves a top left to bottom right gradient along itself by [share] of its length.
class _AlongDiagonal extends GradientTransform {
  const _AlongDiagonal(this.share);

  final double share;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * share, bounds.height * share, 0);
}

/// Many slanted bands run one after another.
void bandsShimmer(Canvas canvas, Size size, ShimmerFrame frame) => _fill(
      canvas,
      size,
      LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        tileMode: TileMode.repeated,
        colors: [frame.base, frame.highlight, frame.base],
        transform: _AlongDiagonal((frame.t * 4) % 1),
      ),
      const Rect.fromLTWH(0, 0, 84, 48),
    );

/// Rings spread from the finger.
void rippleShimmer(Canvas canvas, Size size, ShimmerFrame frame) {
  canvas.drawRect(Offset.zero & size, _brush(frame.base));
  final center = frame.touch ?? size.center(Offset.zero);
  final reach = size.longestSide * 0.9;
  for (var i = 0; i < 3; i++) {
    final age = (frame.t + i / 3) % 1;
    canvas.drawCircle(
      center,
      reach * age,
      _brush(const Color(0xFF38BDF8).withValues(alpha: (1 - age) * 0.8))
        ..style = PaintingStyle.stroke
        ..strokeWidth = reach * 0.1
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, reach * 0.035),
    );
  }
}

/// A torch follows the finger, or wanders around by itself.
void torchShimmer(Canvas canvas, Size size, ShimmerFrame frame) {
  final around = frame.t * math.pi * 2;
  final center = frame.touch ??
      size.center(
          Offset(math.cos(around) * size.width * 0.35, math.sin(around * 2) * size.height * 0.3));
  _fill(
    canvas,
    size,
    RadialGradient(
      colors: [const Color(0xFFFDE68A), const Color(0xFFFBBF24), frame.base],
      stops: const [0, 0.3, 1],
    ),
    Rect.fromCircle(center: center, radius: math.max(40, size.longestSide * 0.34)),
  );
}

/// A laser runs down and leaves a glow behind.
void scannerShimmer(Canvas canvas, Size size, ShimmerFrame frame) {
  const laser = Color(0xFF22C55E);
  canvas.drawRect(Offset.zero & size, _brush(frame.base));
  final trail = size.height * 0.45;
  final y = frame.t * (size.height + trail);
  final glow = Rect.fromLTWH(0, y - trail, size.width, trail);
  canvas
    ..drawRect(
      glow,
      _brush()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [laser.withValues(alpha: 0), laser.withValues(alpha: 0.75)],
        ).createShader(glow),
    )
    ..drawRect(Rect.fromLTWH(0, y - 2, size.width, 4), _brush(const Color(0xFFBBF7D0)));
}

/// A beam turns around the middle.
void radarShimmer(Canvas canvas, Size size, ShimmerFrame frame) => _fill(
      canvas,
      size,
      SweepGradient(
        colors: [frame.base, frame.base, const Color(0xFF2DD4BF)],
        stops: const [0, 0.55, 1],
        transform: GradientRotation(frame.t * math.pi * 2),
      ),
    );

/// Water rises and falls inside the shapes.
void waterShimmer(Canvas canvas, Size size, ShimmerFrame frame) {
  canvas.drawRect(Offset.zero & size, _brush(frame.base));
  final height = size.height * 0.05;
  final level = size.height * (1 - _breath(frame.t));
  for (final (phase, color) in const [(0.0, Color(0x8038BDF8)), (2.2, Color(0xCC0EA5E9))]) {
    final water = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 6; x += 6) {
      water.lineTo(
        x,
        level + height * math.sin(x / size.width * math.pi * 3 + frame.t * math.pi * 4 + phase),
      );
    }
    water
      ..lineTo(size.width + 6, size.height)
      ..close();
    canvas.drawPath(water, _brush(color));
  }
}

/// Stars twinkle in the dark.
void starsShimmer(Canvas canvas, Size size, ShimmerFrame frame) {
  _fill(
    canvas,
    size,
    const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF1E1B4B), Color(0xFF6D28D9)],
    ),
  );
  final random = math.Random(5);
  final count = (size.width * size.height / 1100).clamp(24, 160).toInt();
  for (var i = 0; i < count; i++) {
    final center = Offset(random.nextDouble() * size.width, random.nextDouble() * size.height);
    final phase = random.nextDouble();
    final radius = 3 + random.nextDouble() * 6;
    final glow = math.pow(math.sin((frame.t * 2 + phase) * math.pi).abs(), 6).toDouble();
    if (glow < 0.02) continue;
    final star = Path();
    for (var corner = 0; corner < 8; corner++) {
      final r = radius * glow * (corner.isEven ? 1 : 0.28);
      final at = center + Offset.fromDirection(corner * math.pi / 4, r);
      corner == 0 ? star.moveTo(at.dx, at.dy) : star.lineTo(at.dx, at.dy);
    }
    canvas.drawPath(star..close(), _brush(const Color(0xFFFEF9C3)));
  }
}

/// Shows [child], a skeleton in any opaque color, in the light of [effect].
class EffectShimmer extends StatelessWidget {
  const EffectShimmer({
    super.key,
    required this.effect,
    required this.loop,
    required this.child,
    this.touch,
  });

  final ShimmerPaint effect;
  final Animation<double> loop;
  final ValueNotifier<Offset?>? touch;
  final Widget child;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        // The mask itself does nothing. It gives the skeleton a layer of its own, so that the
        // light is blended with the skeleton and not with the page behind it.
        child: ShaderMask(
          blendMode: BlendMode.dst,
          shaderCallback: (bounds) =>
              const LinearGradient(colors: [Colors.white, Colors.white]).createShader(bounds),
          child: CustomPaint(
            foregroundPainter: _ShimmerPainter(
              effect: effect,
              loop: loop,
              touch: touch,
              colors: ShimmerUtils.colorsOf(context),
            ),
            child: child,
          ),
        ),
      );
}

class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter({
    required this.effect,
    required this.loop,
    required this.touch,
    required this.colors,
  }) : super(repaint: Listenable.merge([loop, touch]));

  final ShimmerPaint effect;
  final Animation<double> loop;
  final ValueNotifier<Offset?>? touch;
  final (Color, Color) colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final (base, highlight) = colors;
    effect(
      canvas,
      size,
      ShimmerFrame(t: loop.value, base: base, highlight: highlight, touch: touch?.value),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShimmerPainter old) =>
      old.effect != effect || old.loop != loop || old.touch != touch || old.colors != colors;
}
