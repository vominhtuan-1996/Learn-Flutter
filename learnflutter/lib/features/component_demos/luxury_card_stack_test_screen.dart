import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_shared.dart';
import 'package:learnflutter/shared/widgets/display/luxury_card_stack/luxury_card_stack.dart';

class _LuxuryCard {
  const _LuxuryCard({
    required this.title,
    required this.subtitle,
    required this.story,
    required this.colors,
    this.imageUrl,
  });

  final String title;
  final String subtitle;
  final String story;

  /// Painted artwork, also shown while the photo loads or when it fails.
  final List<Color> colors;
  final String? imageUrl;

  String get tag => 'luxury-card-$title';
}

const _collection = [
  _LuxuryCard(
    title: 'Aurora',
    subtitle: 'Cực quang phương Bắc',
    story: 'Dải sáng tím hồng trôi chậm trên nền trời lạnh. Phiên bản dành cho những đêm dài.',
    colors: [Color(0xFF4C1D95), Color(0xFFEC4899)],
  ),
  _LuxuryCard(
    title: 'Sunset',
    subtitle: 'Giờ vàng',
    story: 'Ánh nắng cuối ngày đọng lại thành sắc hổ phách, ấm và sâu.',
    colors: [Color(0xFFB45309), Color(0xFFF43F5E)],
  ),
  _LuxuryCard(
    title: 'Ocean',
    subtitle: 'Biển sâu',
    story: 'Càng xuống sâu màu xanh càng đặc lại, chỉ còn những vòng sóng ánh vàng.',
    colors: [Color(0xFF0C4A6E), Color(0xFF22D3EE)],
  ),
  _LuxuryCard(
    title: 'Forest',
    subtitle: 'Rừng thường xanh',
    story: 'Màu lá già của những tán cây không rụng, tĩnh lặng quanh năm.',
    colors: [Color(0xFF064E3B), Color(0xFF34D399)],
  ),
  _LuxuryCard(
    title: 'Onyx',
    subtitle: 'Đá đen nguyên khối',
    story: 'Bề mặt gần như đen tuyền, chỉ lộ vân vàng khi nghiêng dưới ánh sáng.',
    colors: [Color(0xFF020617), Color(0xFF475569)],
  ),
];

const _photos = [
  _LuxuryCard(
    title: 'Mountain',
    subtitle: 'picsum.photos',
    story: 'Ảnh tải từ mạng. Khi chưa có mạng, thẻ dùng nền vẽ sẵn thay thế.',
    colors: [Color(0xFF334155), Color(0xFF94A3B8)],
    imageUrl: 'https://picsum.photos/seed/luxe1/900/900',
  ),
  _LuxuryCard(
    title: 'River',
    subtitle: 'picsum.photos',
    story: 'Cùng một ảnh được dùng ở cả hai màn nên lúc bay không phải tải lại.',
    colors: [Color(0xFF155E75), Color(0xFF67E8F9)],
    imageUrl: 'https://picsum.photos/seed/luxe2/900/900',
  ),
  _LuxuryCard(
    title: 'City',
    subtitle: 'picsum.photos',
    story: 'Vuốt sang thẻ khác rồi đóng: Hero bay về đúng thẻ đang xem.',
    colors: [Color(0xFF3730A3), Color(0xFFA5B4FC)],
    imageUrl: 'https://picsum.photos/seed/luxe3/900/900',
  ),
  _LuxuryCard(
    title: 'Desert',
    subtitle: 'picsum.photos',
    story: 'Lớp phủ tối ở đáy ảnh giữ cho chữ trắng luôn đọc được.',
    colors: [Color(0xFF92400E), Color(0xFFFCD34D)],
    imageUrl: 'https://picsum.photos/seed/luxe4/900/900',
  ),
];

/// [LuxuryCardStackView] combined with a Hero: tap the top card to open it full screen.
class LuxuryCardStackTestScreen extends StatelessWidget {
  const LuxuryCardStackTestScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Luxury Card Stack'),
            bottom: const TabBar(tabs: [Tab(text: 'Bộ sưu tập'), Tab(text: 'Ảnh mạng')]),
          ),
          body: const SafeArea(
            child: TabBarView(
              // Horizontal drags belong to the deck.
              physics: NeverScrollableScrollPhysics(),
              children: [_DeckDemo(cards: _collection), _DeckDemo(cards: _photos)],
            ),
          ),
        ),
      );
}

class _DeckDemo extends StatefulWidget {
  const _DeckDemo({required this.cards});

  final List<_LuxuryCard> cards;

  @override
  State<_DeckDemo> createState() => _DeckDemoState();
}

class _DeckDemoState extends State<_DeckDemo> with SingleTickerProviderStateMixin {
  late final _controller = LuxuryCardStackController(vsync: this);
  bool _slowMotion = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(int index) => Navigator.of(context).push(heroRoute(
        context,
        slowMotion: _slowMotion,
        builder: (_) => _LuxuryDetail(
          cards: widget.cards,
          initial: index,
          // Keeps the deck in step, so the Hero always lands on the top card.
          onPageChanged: _controller.jumpTo,
        ),
      ));

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              HeroSlowMotionTile(
                value: _slowMotion,
                onChanged: (value) => setState(() => _slowMotion = value),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: LuxuryCardStackView(
                  items: widget.cards,
                  controller: _controller,
                  cardSize: Size(
                    math.min(constraints.maxWidth * 0.76, 360),
                    math.min(constraints.maxWidth * 1.02, 460),
                  ),
                  onCardTap: _open,
                  cardBuilder: (_, card, __) => _LuxuryHero(card: card, isOpen: false),
                ),
              ),
              AnimatedBuilder(animation: _controller, builder: (_, __) => _buildControls()),
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Text(
                  'Ném thẻ theo hướng bất kỳ để đưa ra sau, chạm để mở.',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControls() {
    final count = widget.cards.length;
    final current = _controller.turns % count;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton.filledTonal(
          tooltip: 'Thẻ trước',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: _controller.previous,
        ),
        const SizedBox(width: 16),
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == current ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: i == current
                  ? widget.cards[i].colors.last
                  : Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        const SizedBox(width: 16),
        IconButton.filledTonal(
          tooltip: 'Thẻ sau',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: _controller.next,
        ),
      ],
    );
  }
}

/// The whole card is the Hero; its look is one function of how far it has opened.
class _LuxuryHero extends StatelessWidget {
  const _LuxuryHero({required this.card, required this.isOpen});

  final _LuxuryCard card;
  final bool isOpen;

  @override
  Widget build(BuildContext context) => Hero(
        tag: card.tag,
        createRectTween: heroStraightTween,
        flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
          animation: animation,
          builder: (_, __) => _LuxuryFace(card: card, openness: animation.value),
        ),
        child: _LuxuryFace(card: card, openness: isOpen ? 1 : 0),
      );
}

class _LuxuryFace extends StatelessWidget {
  const _LuxuryFace({required this.card, required this.openness});

  final _LuxuryCard card;

  /// 0 = card in the deck, 1 = header of the detail screen.
  final double openness;

  double _between(double closed, double open) => closed + (open - closed) * openness;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_between(28, 0));
    final artwork = CustomPaint(painter: _ArtworkPainter(card.colors), size: Size.infinite);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            blurRadius: 24,
            offset: const Offset(0, 12),
            color: Colors.black.withValues(alpha: 0.22 * (1 - openness)),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              artwork,
              if (card.imageUrl case final url?)
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  frameBuilder: (_, child, frame, wasLoaded) => wasLoaded
                      ? child
                      : AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: const Duration(milliseconds: 300),
                          child: child,
                        ),
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black54],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(_between(22, 24)),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  // Scales instead of wrapping while the width changes.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: _between(32, 44),
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          card.subtitle,
                          style: TextStyle(color: Colors.white70, fontSize: _between(14, 17)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gradient with fine gold rings, scaled to the box so it stays put during the flight.
class _ArtworkPainter extends CustomPainter {
  const _ArtworkPainter(this.colors);

  static const int _rings = 14;

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ).createShader(rect),
      )
      ..save()
      ..clipRect(rect);
    final center = Offset(size.width * 0.78, size.height * 0.24);
    for (var i = 1; i <= _rings; i++) {
      canvas.drawCircle(
        center,
        size.shortestSide * 0.09 * i,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFFFDE68A).withValues(alpha: 0.55 * (1 - i / (_rings + 1))),
      );
    }
    canvas
      ..drawCircle(
        center,
        size.shortestSide * 0.05,
        Paint()..color = const Color(0xFFFDE68A),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ArtworkPainter oldDelegate) => oldDelegate.colors != colors;
}

class _LuxuryDetail extends StatefulWidget {
  const _LuxuryDetail({
    required this.cards,
    required this.initial,
    required this.onPageChanged,
  });

  final List<_LuxuryCard> cards;
  final int initial;
  final ValueChanged<int> onPageChanged;

  @override
  State<_LuxuryDetail> createState() => _LuxuryDetailState();
}

class _LuxuryDetailState extends State<_LuxuryDetail> {
  late final _pages = PageController(initialPage: widget.initial);
  late int _page = widget.initial;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.cards.length,
            onPageChanged: (page) {
              setState(() => _page = page);
              widget.onPageChanged(page);
            },
            itemBuilder: (context, index) => HeroMode(
              enabled: index == _page,
              child: _buildPage(context, widget.cards[index]),
            ),
          ),
          const HeroCloseButton(),
        ],
      ),
    );
  }

  Widget _buildPage(BuildContext context, _LuxuryCard card) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.58,
          child: _LuxuryHero(card: card, isOpen: true),
        ),
        HeroLateEntrance(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(card.story, style: textTheme.bodyLarge?.copyWith(height: 1.5)),
                const SizedBox(height: 16),
                Text(
                  'Vuốt ngang để xem thẻ khác (${widget.cards.indexOf(card) + 1}/'
                  '${widget.cards.length})',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
