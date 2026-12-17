import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_shared.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_surreal_screen.dart';

/// Experimental Hero flights where the shuttle does far more than resize a widget.
class HeroBoldScreen extends StatefulWidget {
  const HeroBoldScreen({super.key});

  @override
  State<HeroBoldScreen> createState() => _HeroBoldScreenState();
}

class _HeroBoldScreenState extends State<HeroBoldScreen> {
  /// Longer than a regular transition: these flights are the show.
  static const int _flightMilliseconds = 900;

  bool _slowMotion = false;

  void _open(Widget page) => Navigator.of(context).push(heroRoute(
        context,
        slowMotion: _slowMotion,
        milliseconds: _flightMilliseconds,
        builder: (_) => page,
      ));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hero táo bạo')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          children: [
            HeroSlowMotionTile(
              value: _slowMotion,
              onChanged: (value) => setState(() => _slowMotion = value),
            ),
            HeroSection(
              title: '1. Vỡ mảnh rồi ghép lại',
              description:
                  'Bức tranh vỡ thành 80 mảnh, bay xoáy rồi tự ghép lại ở màn mới. Shuttle '
                  'là một CustomPainter: ghi tranh vào Picture một lần mỗi khung, rồi vẽ từng mảnh.',
              child: GestureDetector(
                onTap: () => _open(const _ShatterDetail()),
                child: const SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: _ShatterHero(radius: heroCardRadius),
                ),
              ),
            ),
            HeroSection(
              title: '2. Lật thẻ 3D',
              description:
                  'Thẻ vừa bay vừa lật 180 độ: cất cánh mặt trước, hạ cánh mặt sau. Đổi mặt '
                  'đúng lúc thẻ vuông góc với mắt nên không thấy vết cắt.',
              child: Center(
                child: GestureDetector(
                  onTap: () => _open(const _FlipDetail()),
                  child: const SizedBox(width: 260, child: _FlipHero(showsBack: false)),
                ),
              ),
            ),
            HeroSection(
              title: '3. Xòe bộ bài',
              description: 'Sáu Hero cất cánh từ một xấp bài, lệch nhịp nhau và bay vòng lên trước '
                  'khi vào lưới. Độ trễ nằm trong RectTween riêng của từng lá.',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _open(const _DeckDetail()),
                child: const _Deck(),
              ),
            ),
            HeroSection(
              title: '4. Giọt thạch',
              description: 'Giọt tròn rung như thạch rồi nở thành tấm ảnh. Hình dạng là một '
                  'superellipse có số mũ tăng dần, khung thì co giãn ngang dọc ngược pha nhau.',
              child: Center(
                child: GestureDetector(
                  onTap: () => _open(const _JellyDetail()),
                  child: const SizedBox.square(dimension: 150, child: _JellyHero(isOpen: false)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                icon: const Icon(Icons.local_fire_department_rounded),
                label: const Text('Xem hiệu ứng siêu thực'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const HeroSurrealScreen()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 0 at both ends of the flight, 1 in the middle.
double _bump(double t) => math.sin(math.pi * t.clamp(0.0, 1.0));

// ── 1. Shatter ──────────────────────────────────────────────────────────────

class _ShatterHero extends StatelessWidget {
  const _ShatterHero({required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) => Hero(
        tag: 'hero-shatter',
        createRectTween: heroStraightTween,
        flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
          animation: animation,
          builder: (_, __) => CustomPaint(
            painter: _ShatterPainter(progress: animation.value, radius: radius),
          ),
        ),
        child: CustomPaint(
          size: Size.infinite,
          painter: _ShatterPainter(progress: 0, radius: radius),
        ),
      );
}

class _ShatterPainter extends CustomPainter {
  const _ShatterPainter({required this.progress, required this.radius});

  static const int _columns = 10;
  static const int _rows = 8;

  /// Share of the flight by which the last piece trails the first.
  static const double _maxDelay = 0.3;

  final double progress;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) {
      _paintSunset(canvas, size);
      return;
    }

    final recorder = ui.PictureRecorder();
    _paintSunset(Canvas(recorder), size);
    final picture = recorder.endRecording();
    final tile = Size(size.width / _columns, size.height / _rows);
    // Fixed seed: every frame must give a piece the same path.
    final random = math.Random(7);

    for (var row = 0; row < _rows; row++) {
      for (var column = 0; column < _columns; column++) {
        final angle = random.nextDouble() * 2 * math.pi;
        final distance = 60 + random.nextDouble() * 140;
        final turns = (random.nextDouble() - 0.5) * 2;
        final delay = _maxDelay * column / (_columns - 1);
        final scatter = _bump((progress - delay) / (1 - _maxDelay));

        final home = Offset((column + 0.5) * tile.width, (row + 0.5) * tile.height);
        // The direction turns while the piece is away, which bends its path into a swirl.
        final drift = Offset.fromDirection(angle + scatter * 1.2, distance * scatter);

        canvas
          ..save()
          ..translate(home.dx + drift.dx, home.dy + drift.dy)
          ..rotate(turns * math.pi * scatter)
          ..scale(1 - 0.35 * scatter)
          // Half a pixel of overlap hides the seams while the pieces sit together.
          ..clipRect(Rect.fromCenter(
            center: Offset.zero,
            width: tile.width + 1,
            height: tile.height + 1,
          ))
          ..translate(-home.dx, -home.dy);
        canvas
          ..drawPicture(picture)
          ..restore();
      }
    }
    picture.dispose();
  }

  void _paintSunset(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final width = size.width;
    final height = size.height;

    Path ridge(List<double> heights) {
      final path = Path()..moveTo(0, height);
      for (var i = 0; i < heights.length; i++) {
        path.lineTo(width * i / (heights.length - 1), height * heights[i]);
      }
      return path
        ..lineTo(width, height)
        ..close();
    }

    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)))
      ..drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF312E81), Color(0xFFDB2777), Color(0xFFFBBF24)],
          ).createShader(rect),
      )
      ..drawCircle(
        Offset(width * 0.64, height * 0.46),
        height * 0.17,
        Paint()..color = const Color(0xFFFEF3C7),
      )
      ..drawPath(
        ridge(const [0.72, 0.5, 0.66, 0.42, 0.7, 0.55, 0.68]),
        Paint()..color = const Color(0xFF6D28D9),
      )
      ..drawPath(
        ridge(const [0.8, 0.88, 0.68, 0.84, 0.74, 0.9, 0.78]),
        Paint()..color = const Color(0xFF1E1B4B),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ShatterPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.radius != radius;
}

class _ShatterDetail extends StatelessWidget {
  const _ShatterDetail();

  @override
  Widget build(BuildContext context) => const HeroDetailPage(
        title: 'Hoàng hôn trên núi',
        description: 'Mỗi mảnh có hướng bay, góc xoay và độ trễ riêng. Ở hai đầu chuyến bay độ tán '
            'bằng 0, nên tranh liền lại đúng như ban đầu.',
        child: SizedBox(height: 320, child: _ShatterHero(radius: heroCardRadius)),
      );
}

// ── 2. 3D flip ──────────────────────────────────────────────────────────────

class _FlipHero extends StatelessWidget {
  const _FlipHero({required this.showsBack});

  final bool showsBack;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: _BankCard.size.width / _BankCard.size.height,
        child: Hero(
          tag: 'hero-flip',
          createRectTween: heroStraightTween,
          flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
            animation: animation,
            builder: (_, __) => _flipped(animation.value),
          ),
          child: _BankCard(isBack: showsBack),
        ),
      );

  Widget _flipped(double t) {
    final isBack = t > 0.5;
    // The back starts half a turn away, otherwise it would land mirrored.
    final angle = math.pi * (isBack ? t - 1 : t);
    final lift = 1 + 0.2 * _bump(t);
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0015)
        ..rotateY(angle)
        ..rotateZ(0.12 * _bump(t))
        ..multiply(Matrix4.diagonal3Values(lift, lift, 1)),
      child: _BankCard(isBack: isBack),
    );
  }
}

class _BankCard extends StatelessWidget {
  const _BankCard({required this.isBack});

  static const size = Size(320, 200);

  final bool isBack;

  @override
  Widget build(BuildContext context) {
    // Laid out once at a fixed size, then scaled with the flight.
    return FittedBox(
      child: SizedBox.fromSize(
        size: size,
        child: Material(
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isBack
                    ? const [Color(0xFF334155), Color(0xFF0F172A)]
                    : const [Color(0xFF0F172A), Color(0xFF4338CA)],
              ),
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white, fontSize: 16),
              child: isBack ? _buildBack() : _buildFront(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFront() => const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.memory_rounded, color: Color(0xFFFCD34D), size: 40),
                Spacer(),
                Icon(Icons.contactless_rounded, color: Colors.white70, size: 28),
              ],
            ),
            Spacer(),
            Text('••••  ••••  ••••  2026', style: TextStyle(fontSize: 20, letterSpacing: 1)),
            SizedBox(height: 12),
            Text('LEARN FLUTTER', style: TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
      );

  Widget _buildBack() => Column(
        children: [
          const SizedBox(height: 28),
          const SizedBox(
            height: 40,
            width: double.infinity,
            child: ColoredBox(color: Colors.black),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                const Expanded(
                  child: SizedBox(height: 36, child: ColoredBox(color: Colors.white70)),
                ),
                Container(
                  height: 36,
                  width: 64,
                  alignment: Alignment.center,
                  color: Colors.white,
                  child: const Text('•••', style: TextStyle(color: Colors.black)),
                ),
              ],
            ),
          ),
        ],
      );
}

class _FlipDetail extends StatelessWidget {
  const _FlipDetail();

  @override
  Widget build(BuildContext context) => const HeroDetailPage(
        title: 'Mặt sau của thẻ',
        description: 'Ở nửa đầu shuttle vẽ mặt trước, nửa sau vẽ mặt sau. setEntry(3, 2, ...) tạo '
            'phối cảnh, còn lift phóng to nhẹ ở giữa để thẻ như được nhấc khỏi mặt bàn.',
        child: _FlipHero(showsBack: true),
      );
}

// ── 3. Deck of cards ────────────────────────────────────────────────────────

const _suits = <(IconData, List<Color>)>[
  (Icons.bolt_rounded, [Color(0xFFF59E0B), Color(0xFFEF4444)]),
  (Icons.water_drop_rounded, [Color(0xFF38BDF8), Color(0xFF2563EB)]),
  (Icons.eco_rounded, [Color(0xFF4ADE80), Color(0xFF0F766E)]),
  (Icons.favorite_rounded, [Color(0xFFFB7185), Color(0xFFBE185D)]),
  (Icons.star_rounded, [Color(0xFFA78BFA), Color(0xFF6D28D9)]),
  (Icons.diamond_rounded, [Color(0xFF22D3EE), Color(0xFF4338CA)]),
];

/// Delays and lifts one card's flight, so the deck fans out instead of moving as a block.
class _DealTween extends RectTween {
  _DealTween({super.begin, super.end, required this.index});

  static const double _stagger = 0.08;
  static const double _lift = 90;

  final int index;

  static double progressOf(int index, double t) {
    final start = index * _stagger;
    return Interval(start, start + 1 - _stagger * (_suits.length - 1)).transform(t);
  }

  @override
  Rect? lerp(double t) {
    final progress = progressOf(index, t);
    return Rect.lerp(begin, end, progress)?.shift(Offset(0, -_lift * _bump(progress)));
  }
}

class _DeckCard extends StatelessWidget {
  const _DeckCard({required this.index, required this.isFanned});

  final int index;
  final bool isFanned;

  double get _fanAngle => (index - (_suits.length - 1) / 2) * 0.16;

  @override
  Widget build(BuildContext context) => Hero(
        tag: 'hero-deck-$index',
        createRectTween: (begin, end) => _DealTween(begin: begin, end: end, index: index),
        flightShuttleBuilder: (_, animation, direction, ___, ____) => AnimatedBuilder(
          animation: animation,
          builder: (_, __) {
            // The tween always runs 0 -> 1 in flight direction; `animation` reverses on pop.
            final isPush = direction == HeroFlightDirection.push;
            final flown =
                _DealTween.progressOf(index, isPush ? animation.value : 1 - animation.value);
            final fan = isPush ? 1 - flown : flown;
            final spin = math.pi * 2 * flown * (isPush ? 1 : -1);
            return _face(_fanAngle * fan + spin);
          },
        ),
        child: _face(isFanned ? _fanAngle : 0),
      );

  Widget _face(double angle) {
    final (icon, colors) = _suits[index];
    return Transform.rotate(
      angle: angle,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: HeroArtwork(icon: icon, colors: colors, radius: 16),
      ),
    );
  }
}

class _Deck extends StatelessWidget {
  const _Deck();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 190,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < _suits.length; i++)
              Transform.translate(
                offset: Offset((i - (_suits.length - 1) / 2) * 30, 0),
                child: SizedBox(
                  width: 96,
                  height: 136,
                  child: _DeckCard(index: i, isFanned: true),
                ),
              ),
          ],
        ),
      );
}

class _DeckDetail extends StatelessWidget {
  const _DeckDetail();

  @override
  Widget build(BuildContext context) => HeroDetailPage(
        title: 'Sáu chuyến bay',
        description:
            'Flutter tự ghép mọi cặp Hero cùng tag và cho bay song song. Phần biên đạo chỉ '
            'là mỗi lá đọc animation trong một Interval khác nhau.',
        // Not a lazy grid: a Hero that is not built has nowhere to land.
        child: Column(
          children: [
            for (var row = 0; row < _suits.length; row += 3)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    for (var i = row; i < row + 3; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: AspectRatio(
                            aspectRatio: 96 / 136,
                            child: _DeckCard(index: i, isFanned: false),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
}

// ── 4. Jelly ────────────────────────────────────────────────────────────────

/// Width and height wobble in opposite phase, so the blob seems to keep its volume.
class _JellyTween extends RectTween {
  _JellyTween({super.begin, super.end});

  @override
  Rect? lerp(double t) {
    final rect = Rect.lerp(begin, end, t);
    if (rect == null) return null;
    final squash = 0.22 * math.sin(4 * math.pi * t) * (1 - t);
    return Rect.fromCenter(
      center: rect.center,
      width: rect.width * (1 + squash),
      height: rect.height * (1 - squash),
    );
  }
}

/// Superellipse: exponent 2 is an ellipse, larger exponents approach a rounded rectangle.
class _JellyClipper extends CustomClipper<Path> {
  const _JellyClipper(this.progress);

  static const int _points = 120;
  static const double _waviness = 0.16;

  final double progress;

  @override
  Path getClip(Size size) {
    // Squared, so the blob stays round for most of the flight.
    final exponent = 2 + 8 * progress * progress;
    final points = [
      for (var i = 0; i < _points; i++) _pointAt(2 * math.pi * i / _points, exponent, size),
    ];
    return Path()..addPolygon(points, true);
  }

  Offset _pointAt(double angle, double exponent, Size size) {
    double axis(double value) => value.sign * math.pow(value.abs(), 2 / exponent);
    final x = axis(math.cos(angle));
    final y = axis(math.sin(angle));

    // Each edge bends along its own length. Waves by angle would bunch up and tear the corners.
    // Only pushes inwards: anything outside the box would be cut off flat.
    final depth = _waviness * _bump(progress) / 2;
    final phase = 12 * progress;
    return Offset(
      size.width / 2 * (1 + x * (1 - depth * (1 + math.sin(3 * y + phase)))),
      size.height / 2 * (1 + y * (1 - depth * (1 + math.cos(3 * x + phase)))),
    );
  }

  @override
  bool shouldReclip(_JellyClipper oldClipper) => oldClipper.progress != progress;
}

class _JellyHero extends StatelessWidget {
  const _JellyHero({required this.isOpen});

  final bool isOpen;

  @override
  Widget build(BuildContext context) => Hero(
        tag: 'hero-jelly',
        createRectTween: (begin, end) => _JellyTween(begin: begin, end: end),
        flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
          animation: animation,
          builder: (_, __) => _blob(animation.value),
        ),
        child: _blob(isOpen ? 1 : 0),
      );

  Widget _blob(double progress) => ClipPath(
        clipper: _JellyClipper(progress),
        child: const HeroArtwork(
          icon: Icons.bubble_chart_rounded,
          colors: [Color(0xFF34D399), Color(0xFF0891B2)],
          radius: 0,
        ),
      );
}

class _JellyDetail extends StatelessWidget {
  const _JellyDetail();

  @override
  Widget build(BuildContext context) => const HeroDetailPage(
        title: 'Từ giọt thành khung',
        description: 'Công thức superellipse nối liền hình tròn với hình chữ nhật bo góc. Sóng ở '
            'mép và độ co giãn đều tắt dần về 0 khi hạ cánh.',
        child: SizedBox(height: 280, child: _JellyHero(isOpen: true)),
      );
}
