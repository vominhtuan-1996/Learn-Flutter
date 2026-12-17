import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/nested/widgets/nested_header_view.dart';

const _ink = Color(0xFF111827);

TextStyle _white(double size) =>
    TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w800, height: 1.2);

/// Moves and resizes [child] from [open] to [closed] as the header shrinks.
Widget _fly(double collapse, {required Rect open, required Rect closed, required Widget child}) =>
    Positioned.fromRect(rect: Rect.lerp(open, closed, collapse)!, child: child);

Widget _label(String text, {Alignment alignment = Alignment.centerLeft}) =>
    FittedBox(alignment: alignment, child: Text(text, style: _white(28)));

/// The cover zooms when pulled, and the portrait flies into the toolbar.
Widget coverHeader(HeaderFrame frame) {
  final height = frame.size.height;
  final avatarTop = height - 104;
  return Stack(
    children: [
      Positioned.fill(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: frame.collapse * 12,
            sigmaY: frame.collapse * 12,
            tileMode: TileMode.clamp,
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0EA5E9), Color(0xFF4338CA), Color(0xFF831843)],
              ),
            ),
            child: Center(
              child: Transform.scale(
                scale: 1 + frame.pull / 160,
                child: const Icon(Icons.landscape_rounded, size: 210, color: Colors.white24),
              ),
            ),
          ),
        ),
      ),
      _fly(
        frame.collapse,
        open: Rect.fromLTWH(20, avatarTop, 84, 84),
        closed: Rect.fromCircle(center: Offset(76, frame.toolbarCenter), radius: 18),
        child: const DecoratedBox(
          decoration: ShapeDecoration(
            color: Color(0xFFF59E0B),
            shape: CircleBorder(side: BorderSide(color: Colors.white, width: 3)),
          ),
          child: FittedBox(
            child: Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.pets_rounded, color: Colors.white),
            ),
          ),
        ),
      ),
      _fly(
        frame.collapse,
        open: Rect.fromLTWH(120, avatarTop + 24, 200, 36),
        closed: Rect.fromLTWH(104, frame.toolbarCenter - 13, 180, 26),
        child: _label('Mèo Mun'),
      ),
    ],
  );
}

/// The sun goes down behind the mountains, which move at different speeds.
Widget sunsetHeader(HeaderFrame frame) => Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _SunsetPainter(frame))),
        _fly(
          frame.collapse,
          open: Rect.fromLTWH(24, frame.top + 64, 220, 42),
          closed: Rect.fromLTWH(60, frame.toolbarCenter - 13, 180, 26),
          child: _label('Sa Pa, 17:42'),
        ),
      ],
    );

class _SunsetPainter extends CustomPainter {
  const _SunsetPainter(this.frame);

  final HeaderFrame frame;

  @override
  void paint(Canvas canvas, Size size) {
    final t = frame.collapse;
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xFF0369A1), const Color(0xFF0F172A), t)!,
            Color.lerp(const Color(0xFFFDBA74), const Color(0xFF581C87), t)!,
          ],
        ).createShader(area),
    );
    final sun = Offset(size.width * 0.72, lerpDouble(size.height * 0.42, size.height + 50, t)!);
    final radius = 34 + frame.pull * 0.12;
    canvas
      ..drawCircle(sun, radius * 1.7, Paint()..color = const Color(0x33FDE68A))
      ..drawCircle(
        sun,
        radius,
        Paint()..color = Color.lerp(const Color(0xFFFEF3C7), const Color(0xFFEA580C), t)!,
      );
    const layers = [
      (0.42, 0.9, Color(0xFF7C3AED), 0.0),
      (0.28, 1.4, Color(0xFF4C1D95), 1.8),
      (0.14, 2.1, Color(0xFF1E1B4B), 4.0),
    ];
    for (final (rise, waves, color, phase) in layers) {
      // The nearer the mountains, the less they sink.
      final base = size.height * (1 - rise * (1 - t * 0.6));
      final ridge = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 8; x += 8) {
        final at = x / size.width * math.pi * 2 * waves + phase;
        ridge.lineTo(
          x,
          base - (math.sin(at) * 20 + math.sin(at * 2.3) * 9) * (1 - t) * (1 + frame.pull / 200),
        );
      }
      ridge
        ..lineTo(size.width + 8, size.height)
        ..close();
      canvas.drawPath(ridge, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SunsetPainter old) => true;
}

/// The lower edge hangs like a drop, deeper when pulled and flat when closed.
Widget liquidHeader(HeaderFrame frame) => ClipPath(
      clipper: _DropClipper(hang: 46 * (1 - frame.collapse), pull: frame.pull),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D9488), Color(0xFF2563EB)],
          ),
        ),
        child: Stack(
          children: [
            for (final (x, y, size, speed) in const [
              (0.1, 0.35, 70.0, 0.9),
              (0.75, 0.2, 110.0, 0.5),
              (0.5, 0.6, 46.0, 1.4),
            ])
              Positioned(
                left: frame.size.width * x,
                top: frame.size.height * y + frame.pull * 0.3 * speed - frame.collapse * 60 * speed,
                child: Container(
                  width: size,
                  height: size,
                  decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                ),
              ),
            _fly(
              frame.collapse,
              open: Rect.fromLTWH(40, frame.size.height * 0.45, frame.size.width - 80, 46),
              closed: Rect.fromLTWH(60, frame.toolbarCenter - 13, frame.size.width - 120, 26),
              child: _label('Giọt nước', alignment: Alignment.center),
            ),
          ],
        ),
      ),
    );

class _DropClipper extends CustomClipper<Path> {
  const _DropClipper({required this.hang, required this.pull});

  final double hang;
  final double pull;

  @override
  Path getClip(Size size) {
    final middle = size.width / 2;
    // The sides hold on while the middle follows the finger.
    final side = size.height - hang - pull * 0.8;
    return Path()
      ..lineTo(0, side)
      ..cubicTo(middle * 0.6, side, middle * 0.55, size.height, middle, size.height)
      ..cubicTo(middle * 1.45, size.height, middle * 1.4, side, size.width, side)
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(_DropClipper old) => old.hang != hang || old.pull != pull;
}

const _cards = [
  ('Tiết kiệm', Color(0xFF0F766E)),
  ('Du lịch', Color(0xFFB45309)),
  ('Mua sắm', Color(0xFFBE185D)),
  ('Chi tiêu', Color(0xFF4F46E5)),
];

/// A fan of bank cards closes into a small pile in the toolbar.
Widget walletHeader(HeaderFrame frame) {
  final width = math.min(frame.size.width * 0.68, 300.0);
  final center = frame.size.width / 2;
  return ColoredBox(
    color: _ink,
    child: Stack(
      children: [
        for (var i = 0; i < _cards.length; i++)
          _fly(
            Curves.easeInOut.transform(frame.collapse),
            open: Rect.fromLTWH(
              center - width / 2,
              frame.top + 52 + i * (30 + frame.pull * 0.12),
              width,
              width * 0.5,
            ),
            closed: Rect.fromLTWH(
              frame.size.width - 66 - i * 4,
              frame.toolbarCenter - 15 + i * 2,
              44,
              26,
            ),
            child: Transform.rotate(
              angle: (i - 1.5) * (0.05 + frame.pull / 900) * (1 - frame.collapse),
              child: FittedBox(
                child: Container(
                  width: 280,
                  height: 140,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: _cards[i].$2,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 10)],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_cards[i].$1, style: _white(18)),
                      const Icon(Icons.contactless_rounded, color: Colors.white70),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: 60,
          top: frame.toolbarCenter - 13,
          child: Text('Ví của tôi', style: _white(20)),
        ),
      ],
    ),
  );
}

/// A record rolls into the toolbar while the player gets smaller.
Widget playerHeader(HeaderFrame frame) {
  final center = frame.size.width / 2;
  final body = frame.size.height - frame.top;
  final disc = math.max(40.0, body - 130);
  return DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7F1D1D), _ink],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 70,
          child: CustomPaint(painter: _BarsPainter(frame)),
        ),
        _fly(
          frame.collapse,
          open: Rect.fromCenter(
            center: Offset(center, frame.top + 24 + disc / 2),
            width: disc,
            height: disc,
          ),
          closed: Rect.fromCircle(center: Offset(78, frame.toolbarCenter), radius: 20),
          child: Transform.rotate(
            angle: -frame.collapse * math.pi * 3 + frame.pull / 50,
            child: const FittedBox(child: _Record()),
          ),
        ),
        _fly(
          frame.collapse,
          open: Rect.fromLTWH(center - 120, frame.size.height - 92, 240, 36),
          closed: Rect.fromLTWH(center - 80, frame.toolbarCenter - 12, 160, 24),
          child: _label('Bản nhạc đêm', alignment: Alignment.center),
        ),
      ],
    ),
  );
}

class _Record extends StatelessWidget {
  const _Record();

  @override
  Widget build(BuildContext context) => Container(
        width: 200,
        height: 200,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            colors: [
              Colors.black,
              Color(0xFF52525B),
              Colors.black,
              Color(0xFF52525B),
              Colors.black,
            ],
          ),
        ),
        alignment: Alignment.center,
        child: const CircleAvatar(
          radius: 42,
          backgroundColor: Color(0xFFF97316),
          child: Icon(Icons.music_note_rounded, size: 46, color: Colors.white),
        ),
      );
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter(this.frame);

  final HeaderFrame frame;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 36;
    final step = size.width / count;
    final paint = Paint()
      ..color = const Color(0x55F97316)
      ..strokeWidth = step * 0.55
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final beat = math.sin(i * 0.9 + frame.collapse * 14 + frame.pull / 18) * math.sin(i * 0.37);
      final height = (6 + beat.abs() * (46 + frame.pull * 0.2)) * (1 - frame.collapse * 0.8);
      final x = (i + 0.5) * step;
      canvas.drawLine(Offset(x, size.height), Offset(x, size.height - height), paint);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => true;
}

/// A paper map folds up like an accordion.
Widget foldHeader(HeaderFrame frame) {
  const strips = 6;
  final toolbar = frame.top + HeaderFrame.toolbarHeight;
  final space = math.max(0.0, frame.size.height - toolbar);
  // Laid flat, the map is as high as the open header.
  final flat = space - frame.pull + frame.collapse * 230;
  final strip = math.max(flat, space) / strips;
  final shown = space / strips;
  final angle = foldAngle(strip, shown);
  return ColoredBox(
    color: const Color(0xFF1C1917),
    child: Stack(
      children: [
        Positioned(
          left: 60,
          top: frame.toolbarCenter - 13,
          child: Text('Bản đồ giấy', style: _white(20)),
        ),
        if (shown > 0.5)
          for (var i = 0; i < strips; i++)
            Positioned(
              left: 12,
              right: 12,
              // Even strips hang from their upper edge, odd ones stand on their lower edge.
              top: toolbar + (i.isEven ? i * shown : (i + 1) * shown - strip),
              height: strip,
              child: Transform(
                alignment: i.isEven ? Alignment.topCenter : Alignment.bottomCenter,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, _foldPerspective)
                  ..rotateX(i.isEven ? angle : -angle),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: math.sin(angle) * (i.isEven ? 0.5 : 0.2)),
                  ),
                  child: CustomPaint(painter: _MapPainter(index: i, count: strips)),
                ),
              ),
            ),
      ],
    ),
  );
}

const _foldPerspective = 0.002;

/// The tilt at which a strip of [length] looks [shown] high, perspective included.
double foldAngle(double length, double shown) {
  var (low, high) = (0.0, math.pi / 2);
  for (var i = 0; i < 24; i++) {
    final angle = (low + high) / 2;
    final height = length * math.cos(angle) / (1 + _foldPerspective * length * math.sin(angle));
    if (height > shown) {
      low = angle;
    } else {
      high = angle;
    }
  }
  return low;
}

/// One horizontal strip of the map.
class _MapPainter extends CustomPainter {
  const _MapPainter({required this.index, required this.count});

  final int index;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final (w, h) = (size.width, size.height * count);
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(0, -index * size.height)
      ..drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFFEF3C7))
      ..drawOval(
        Rect.fromLTWH(w * 0.5, h * 0.08, w * 0.6, h * 0.5),
        Paint()..color = const Color(0xFF7DD3FC),
      )
      ..drawOval(
        Rect.fromLTWH(w * 0.05, h * 0.5, w * 0.42, h * 0.4),
        Paint()..color = const Color(0xFF86EFAC),
      );
    for (var i = 1; i < 8; i++) {
      canvas.drawLine(Offset(w * i / 8, 0), Offset(w * i / 8, h), stroke(Colors.black12, 1));
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.2)
        ..cubicTo(w * 0.5, h * 0.2, w * 0.3, h * 0.7, w, h * 0.85),
      stroke(const Color(0xFFF97316), 7),
    );
    final cross = Offset(w * 0.78, h * 0.76);
    for (final x in [-1.0, 1.0]) {
      canvas.drawLine(
        cross + Offset(-11 * x, -11),
        cross + Offset(11 * x, 11),
        stroke(const Color(0xFFDC2626), 6),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.index != index || old.count != count;
}
