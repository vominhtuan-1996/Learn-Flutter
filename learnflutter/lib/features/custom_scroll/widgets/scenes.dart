import 'dart:math' as math;
import 'dart:ui' show PathMetric, PointMode, lerpDouble;

import 'package:flutter/material.dart';

const _night = Color(0xFF0B1020);
const _colors = [
  Color(0xFFF97316),
  Color(0xFFDB2777),
  Color(0xFF7C3AED),
  Color(0xFF2563EB),
  Color(0xFF0D9488),
];
const _places = [
  ('Biển', Icons.waves_rounded),
  ('Rừng', Icons.forest_rounded),
  ('Núi', Icons.landscape_rounded),
  ('Thành phố', Icons.location_city_rounded),
  ('Vũ trụ', Icons.rocket_launch_rounded),
];

/// The part of [progress] between [from] and [to], stretched to 0..1.
double _span(double progress, double from, double to) =>
    ((progress - from) / (to - from)).clamp(0.0, 1.0);

TextStyle _white(double size) =>
    TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w800, height: 1.15);

class _Poster extends StatelessWidget {
  const _Poster({required this.index, this.shift = 0, this.radius = 28});

  final int index;

  /// Sideways offset of the picture against the card, for parallax.
  final double shift;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final (title, icon) = _places[index];
    final color = _colors[index];
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.black, 0.45)!],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: Offset(shift, 0),
              child: Icon(icon, size: 170, color: Colors.white24),
            ),
            Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(title, style: _white(34)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scrolling down moves a row of posters sideways.
Widget sidewaysScene(Size size, double progress) {
  final width = size.width * 0.78;
  const gap = 16.0;
  final total = gap + _places.length * (width + gap);
  final x = -progress * (total - size.width);
  return ColoredBox(
    color: _night,
    child: Stack(
      children: [
        for (var i = 0; i < _places.length; i++)
          Positioned(
            left: x + gap + i * (width + gap),
            top: size.height * 0.14,
            width: width,
            height: size.height * 0.72,
            child: _Poster(
              index: i,
              shift: (x + gap + i * (width + gap) + width / 2 - size.width / 2) * -0.35,
            ),
          ),
        Positioned(
          left: gap,
          right: gap,
          bottom: size.height * 0.06,
          child: LinearProgressIndicator(
            value: progress,
            color: Colors.white,
            backgroundColor: Colors.white24,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    ),
  );
}

/// The top card is thrown off the pile, one after another.
Widget deckScene(Size size, double progress) {
  final last = _places.length - 1;
  final gone = progress * last;
  return ColoredBox(
    color: _night,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (var i = last; i >= 0; i--)
          if (gone - i < 1)
            Builder(builder: (_) {
              final thrown = Curves.easeIn.transform((gone - i).clamp(0.0, 1.0));
              final depth = math.max(0.0, i - gone);
              final side = i.isEven ? 1 : -1;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.translationValues(
                  side * thrown * size.width * 1.3,
                  depth * 26 - thrown * size.height * 0.35,
                  0,
                )
                  ..rotateZ(side * thrown * 0.9)
                  ..multiply(Matrix4.diagonal3Values(1 - depth * 0.07, 1 - depth * 0.07, 1)),
                child: SizedBox(
                  width: size.width * 0.74,
                  height: size.height * 0.58,
                  child: _Poster(index: i),
                ),
              );
            }),
      ],
    ),
  );
}

/// The posters are the sides of a turning box.
Widget cubeScene(Size size, double progress) {
  final turn = progress * (_places.length - 1);
  final half = size.width / 2;
  final visible = [
    for (var i = 0; i < _places.length; i++)
      if ((i - turn).abs() < 1) i,
  ]..sort((a, b) => (b - turn).abs().compareTo((a - turn).abs()));
  // Steps back during the turn, so the edge does not poke out of the screen.
  final back = math.sin((turn % 1) * math.pi) * 160;
  return ColoredBox(
    color: Colors.black,
    child: Stack(
      fit: StackFit.expand,
      children: [
        for (final i in visible)
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0011)
              ..multiply(Matrix4.translationValues(0, 0, half + back))
              ..rotateY((turn - i) * math.pi / 2)
              ..multiply(Matrix4.translationValues(0, 0, -half)),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: (i - turn).abs() * 0.6),
              ),
              child: _Poster(index: i, radius: 0),
            ),
          ),
      ],
    ),
  );
}

/// The next place opens as a growing circle, each time from another corner.
Widget wipeScene(Size size, double progress) {
  final step = progress * (_places.length - 1);
  const origins = [
    Alignment.center,
    Alignment.bottomRight,
    Alignment.topLeft,
    Alignment.bottomLeft,
    Alignment.center,
  ];
  return Stack(
    fit: StackFit.expand,
    children: [
      for (var i = 0; i < _places.length; i++)
        if (step > i - 1 && step < i + 1)
          ClipPath(
            clipper: _CircleClipper(
              origin: origins[i],
              open: Curves.easeInOut.transform((step - i + 1).clamp(0.0, 1.0)),
            ),
            child: _Poster(index: i, radius: 0),
          ),
    ],
  );
}

class _CircleClipper extends CustomClipper<Path> {
  const _CircleClipper({required this.origin, required this.open});

  final Alignment origin;
  final double open;

  @override
  Path getClip(Size size) {
    final center = origin.alongSize(size);
    final reach = Offset(
      math.max(center.dx, size.width - center.dx),
      math.max(center.dy, size.height - center.dy),
    ).distance;
    return Path()..addOval(Rect.fromCircle(center: center, radius: reach * open));
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.open != open || old.origin != origin;
}

const _story = 'Một ngón tay, một cú vuốt. Từng chữ sáng lên đúng lúc bạn đọc tới nó. '
    'Cuộn chậm thì chuyện kể chậm, cuộn ngược thì chuyện quay về từ đầu.';
final _words = _story.split(' ');

/// The words of a sentence light up as if read aloud.
Widget wordsScene(Size size, double progress) {
  final read = _span(progress, 0.04, 0.94) * _words.length;
  return ColoredBox(
    color: _night,
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: size.width - 56,
            child: Text.rich(
              TextSpan(
                children: [
                  for (var i = 0; i < _words.length; i++)
                    TextSpan(
                      text: '${_words[i]} ',
                      style: TextStyle(
                        color: Colors.white.withValues(
                          alpha: lerpDouble(0.16, 1, (read - i).clamp(0.0, 1.0)),
                        ),
                      ),
                    ),
                ],
              ),
              style: _white(34).copyWith(height: 1.35),
            ),
          ),
        ),
      ),
    ),
  );
}

const _parts = [
  ('Nắp lưng', Icons.layers_rounded, Color(0xFF475569)),
  ('Pin', Icons.battery_full_rounded, Color(0xFF15803D)),
  ('Bo mạch', Icons.memory_rounded, Color(0xFF0E7490)),
  ('Màn hình', Icons.smartphone_rounded, Color(0xFF6D28D9)),
  ('Kính', Icons.crop_portrait_rounded, Color(0xFF60A5FA)),
];

/// A phone tilts, comes apart layer by layer, and goes back together.
Widget explodeScene(Size size, double progress) {
  final open = Curves.easeInOut.transform(
    math.min(_span(progress, 0, 0.45), 1 - _span(progress, 0.65, 1)),
  );
  final height = math.min(size.height * 0.5, size.width);
  return ColoredBox(
    color: _night,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (var i = 0; i < _parts.length; i++)
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0007)
              ..rotateX(-1.05 * open)
              ..rotateZ(-0.5 * open)
              ..multiply(
                Matrix4.translationValues(0, 0, -(i - 2) * (2 + open * size.height * 0.165)),
              ),
            child: Container(
              width: height * 0.52,
              height: height,
              alignment: Alignment.bottomLeft,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _parts[i].$3,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: Colors.white38),
              ),
              child: Row(
                children: [
                  Icon(_parts[i].$2, color: Colors.white),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(child: Text(_parts[i].$1, style: _white(20))),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// Dives through a keyhole into the garden behind the door.
Widget keyholeScene(Size size, double progress) {
  final arrived = _span(progress, 0.7, 1);
  return Stack(
    fit: StackFit.expand,
    children: [
      Transform.scale(
        scale: lerpDouble(1.5, 1, Curves.easeOut.transform(progress))!,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF38BDF8), Color(0xFFFDE68A), Color(0xFF16A34A)],
              stops: [0, 0.58, 0.6],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Align(
                alignment: Alignment(0.45, -0.5),
                child: Icon(Icons.wb_sunny_rounded, size: 90, color: Color(0xFFFACC15)),
              ),
              for (final (x, scale) in const [(-0.8, 1.2), (-0.1, 0.8), (0.75, 1.0)])
                Align(
                  alignment: Alignment(x, 0.3),
                  child:
                      Icon(Icons.park_rounded, size: 120 * scale, color: const Color(0xFF166534)),
                ),
            ],
          ),
        ),
      ),
      CustomPaint(painter: _DoorPainter(progress)),
      Align(
        alignment: const Alignment(0, 0.75),
        child: Opacity(opacity: arrived, child: Text('Bạn đã vào trong', style: _white(30))),
      ),
    ],
  );
}

class _DoorPainter extends CustomPainter {
  const _DoorPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    // Growing by the same factor per step is what looks like steady movement.
    final scale = math.pow(60, _span(progress, 0, 0.85)).toDouble();
    final hole = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 30 * scale)),
      Path()
        ..addPolygon([
          const Offset(-12, 18) * scale,
          const Offset(12, 18) * scale,
          const Offset(27, 92) * scale,
          const Offset(-27, 92) * scale,
        ], true),
    ).shift(center);
    if (30 * scale > size.longestSide) return; // Already through.
    final door = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      hole,
    );
    canvas.drawPath(
      door,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF451A03), Color(0xFF78350F), Color(0xFF451A03)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7 * math.sqrt(scale)
        ..color = const Color(0xFFFBBF24),
    );
  }

  @override
  bool shouldRepaint(_DoorPainter old) => old.progress != progress;
}

/// Flies through a tunnel of glowing frames.
Widget tunnelScene(Size size, double progress) => ColoredBox(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(child: CustomPaint(painter: _TunnelPainter(progress))),
          Transform.scale(
            scale: Curves.easeOutBack.transform(_span(progress, 0.8, 1)),
            child: Text('Tới nơi!', style: _white(48)),
          ),
        ],
      ),
    );

class _TunnelPainter extends CustomPainter {
  const _TunnelPainter(this.progress);

  static const int _frames = 26;
  static const double _gap = 0.55;

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final camera = progress * (_frames + 1) * _gap;
    for (var i = _frames - 1; i >= 0; i--) {
      final depth = (i + 1) * _gap - camera;
      if (depth < 0.12) continue; // Behind the camera.
      final near = 1 / depth;
      // The tunnel bends: frames further away sit further off center.
      final bend = Offset(math.sin(i * 0.35), math.cos(i * 0.27)) *
          (size.width * 0.22 * (1 - 1 / (1 + depth * 0.4)));
      canvas
        ..save()
        ..translate(size.width / 2 + bend.dx, size.height / 2 + bend.dy)
        ..rotate(i * 0.12 + progress * 1.5);
      final box = Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.62 * near,
        height: size.width * 0.62 * near,
      );
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(box, Radius.circular(box.width * 0.18)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (5 * near).clamp(1.0, 44.0)
            ..color = HSVColor.fromAHSV(
              (1.25 - depth / 8).clamp(0.0, 1.0),
              (190 + i * 14) % 360,
              0.75,
              1,
            ).toColor(),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_TunnelPainter old) => old.progress != progress;
}

/// A road draws itself, with a traveler at its tip and places popping up along the way.
Widget journeyScene(Size size, double progress) {
  final metric = _road(size).computeMetrics().first;
  final tip = metric.getTangentForOffset(metric.length * progress)!;
  return ColoredBox(
    color: const Color(0xFF14532D),
    child: Stack(
      children: [
        SizedBox.expand(child: CustomPaint(painter: _RoadPainter(metric, progress))),
        for (var i = 0; i < _places.length; i++) _buildStop(metric, i, progress),
        Positioned(
          left: tip.position.dx - 22,
          top: tip.position.dy - 22,
          child: Transform.rotate(
            // The icon points up, the tangent to the right.
            angle: -tip.angle + math.pi / 2,
            child: const CircleAvatar(
              radius: 22,
              backgroundColor: Colors.white,
              child: Icon(Icons.navigation_rounded, color: Color(0xFFDC2626), size: 28),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _buildStop(PathMetric metric, int index, double progress) {
  final at = (index + 0.5) / _places.length;
  final spot = metric.getTangentForOffset(metric.length * at)!.position;
  return Positioned(
    left: spot.dx - 60,
    top: spot.dy - 74,
    width: 120,
    child: Transform.scale(
      alignment: Alignment.bottomCenter,
      scale: Curves.easeOutBack.transform(_span(progress, at - 0.02, at + 0.05)),
      child: Column(
        children: [
          Icon(_places[index].$2, color: Colors.white, size: 34),
          Text(_places[index].$1, style: _white(15)),
        ],
      ),
    ),
  );
}

Path _road(Size size) {
  final (w, h) = (size.width, size.height);
  return Path()
    ..moveTo(w * 0.2, h * 0.95)
    ..cubicTo(w * 1.15, h * 0.92, w * 1.05, h * 0.68, w * 0.5, h * 0.66)
    ..cubicTo(w * -0.1, h * 0.64, w * -0.05, h * 0.42, w * 0.5, h * 0.4)
    ..cubicTo(w * 1.05, h * 0.38, w * 0.95, h * 0.16, w * 0.4, h * 0.14);
}

class _RoadPainter extends CustomPainter {
  const _RoadPainter(this.metric, this.progress);

  final PathMetric metric;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    Paint stroke(double width, Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color;
    canvas.drawPath(metric.extractPath(0, metric.length), stroke(26, Colors.black26));
    final done = metric.length * progress;
    canvas.drawPath(metric.extractPath(0, done), stroke(26, const Color(0xFF334155)));
    for (var at = 0.0; at < done; at += 28) {
      canvas.drawPath(
        metric.extractPath(at, math.min(at + 14, done)),
        stroke(3, const Color(0xFFFACC15)),
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.progress != progress || old.metric != metric;
}

/// A cloud of dots gathers into a ball, then a ring, then a heart.
Widget particlesScene(Size size, double progress) => ColoredBox(
      color: _night,
      child: SizedBox.expand(child: CustomPaint(painter: _ParticlesPainter(progress))),
    );

typedef _Dot = (double, double, double);

const int _dotCount = 1400;

/// The same dots in each shape, in order of appearance.
final List<List<_Dot>> _shapes = () {
  final random = math.Random(7);
  double any(double reach) => (random.nextDouble() * 2 - 1) * reach;
  const golden = 2.399963;
  return [
    [for (var i = 0; i < _dotCount; i++) (any(1.6), any(2.6), any(1.6))],
    [
      for (var i = 0; i < _dotCount; i++)
        () {
          final y = 1 - 2 * (i + 0.5) / _dotCount;
          final r = math.sqrt(1 - y * y);
          return (r * math.cos(i * golden), y, r * math.sin(i * golden));
        }(),
    ],
    [
      for (var i = 0; i < _dotCount; i++)
        () {
          final around = i * golden;
          final tube = i * 2 * math.pi / _dotCount * 37;
          final r = 0.85 + 0.32 * math.cos(tube);
          return (r * math.cos(around), r * math.sin(around), 0.32 * math.sin(tube));
        }(),
    ],
    [
      for (var i = 0; i < _dotCount; i++)
        () {
          // Spreads the dots evenly from left to right, half on the upper and half on the lower edge.
          final across = any(1);
          final side = math.asin(across.sign * math.pow(across.abs(), 1 / 3));
          final t = i.isEven ? side : math.pi - side;
          // Filled from the middle out, and thickest there.
          final fill = math.sqrt(random.nextDouble());
          final x = 16 * math.pow(math.sin(t), 3) / 16;
          final y =
              -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) /
                  16;
          return (x * fill, y * fill, any(0.4) * math.sqrt(1 - fill * fill));
        }(),
    ],
  ];
}();

class _ParticlesPainter extends CustomPainter {
  const _ParticlesPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final stage = math.min(progress * (_shapes.length - 1), _shapes.length - 1.001);
    final from = _shapes[stage.floor()];
    final to = _shapes[stage.floor() + 1];
    // Rests on each shape for a moment.
    final mix = Curves.easeInOutCubic.transform(_span(stage % 1, 0.1, 0.8));
    // One turn per shape, so each one faces the viewer when it is finished.
    final angle = progress * math.pi * 6;
    final (sin, cos) = (math.sin(angle), math.cos(angle));
    final radius = size.shortestSide * 0.36;
    final center = size.center(Offset.zero);

    final far = <Offset>[];
    final middle = <Offset>[];
    final near = <Offset>[];
    for (var i = 0; i < _dotCount; i++) {
      final x = lerpDouble(from[i].$1, to[i].$1, mix)!;
      final y = lerpDouble(from[i].$2, to[i].$2, mix)!;
      final z = lerpDouble(from[i].$3, to[i].$3, mix)!;
      final depth = z * cos - x * sin;
      final zoom = radius * 3.2 / (3.2 + depth);
      (depth > 0.35
              ? far
              : depth > -0.35
                  ? middle
                  : near)
          .add(center + Offset((x * cos + z * sin) * zoom, y * zoom));
    }
    final color = Color.lerp(
      const Color(0xFF22D3EE),
      const Color(0xFFFB7185),
      _span(progress, 0.45, 0.95),
    )!;
    for (final (dots, width, alpha) in [(far, 2.0, 0.35), (middle, 3.0, 0.7), (near, 4.2, 1.0)]) {
      canvas.drawPoints(
        PointMode.points,
        dots,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlesPainter old) => old.progress != progress;
}
