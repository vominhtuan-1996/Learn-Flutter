import 'package:flutter/material.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_bold_screen.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_shared.dart';

/// Advanced Hero techniques, one section each. Every demo starts from its own section.
class HeroAdvancedScreen extends StatefulWidget {
  const HeroAdvancedScreen({super.key});

  @override
  State<HeroAdvancedScreen> createState() => _HeroAdvancedScreenState();
}

class _HeroAdvancedScreenState extends State<HeroAdvancedScreen> {
  bool _slowMotion = false;

  void _push(WidgetBuilder builder, {bool opaque = true}) => Navigator.of(context)
      .push(heroRoute(context, slowMotion: _slowMotion, opaque: opaque, builder: builder));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hero nâng cao')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          children: [
            HeroSlowMotionTile(
              value: _slowMotion,
              onChanged: (value) => setState(() => _slowMotion = value),
            ),
            HeroSection(
              title: '1. Chữ cùng bay',
              description:
                  'Ảnh và tiêu đề là hai Hero riêng. Trong lúc bay, tiêu đề đổi dần cỡ chữ '
                  'bằng TextStyle.lerp và đi đường thẳng, vì đường cung bóp hẹp khung chữ. Chữ cần bọc Material, vì trên Overlay không có Material '
                  'nào ở trên để lấy style mặc định.',
              child: _SharedTextCard(onTap: () => _push((_) => const _SharedTextDetail())),
            ),
            HeroSection(
              title: '2. Kéo để đóng',
              description: 'Mở ảnh rồi kéo theo hướng bất kỳ. Khi thả, Hero đo vị trí hiện tại của '
                  'ảnh và bay về từ đúng chỗ ngón tay. Route đặt opaque: false để thấy màn dưới.',
              child: _DragCard(onTap: () => _push((_) => const _DragDetail(), opaque: false)),
            ),
            HeroSection(
              title: '3. Vuốt ảnh, bay về đúng chỗ',
              description:
                  'Mỗi ảnh một tag. Vuốt sang ảnh khác rồi đóng, Hero bay về ảnh đang xem, '
                  'không phải ảnh đã mở. HeroMode tắt các trang bên cạnh để chỉ một ảnh bay.',
              child: _PagingStrip(push: _push),
            ),
            HeroSection(
              title: '4. Mở card thành trang',
              description: 'Cả card là một Hero. Trong lúc khung lớn dần, nội dung card mờ đi và '
                  'nội dung trang hiện lên (container transform).',
              child: LayoutBuilder(
                builder: (_, constraints) {
                  final size = Size(constraints.maxWidth, _ContainerHero.closedHeight);
                  return SizedBox.fromSize(
                    size: size,
                    child: GestureDetector(
                      onTap: () => _push((_) => _ContainerHero(closedSize: size, isOpen: true)),
                      child: _ContainerHero(closedSize: size, isOpen: false),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                icon: const Icon(Icons.rocket_launch_rounded),
                label: const Text('Xem hiệu ứng táo bạo'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const HeroBoldScreen()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Artwork that flies between any two sizes and corner radii.
class _ArtHero extends StatelessWidget {
  const _ArtHero({
    required this.tag,
    required this.icon,
    required this.colors,
    required this.radius,
    this.cardRadius = heroCardRadius,
    this.detailRadius = heroDetailRadius,
    this.createRectTween = _arc,
  });

  static RectTween _arc(Rect? begin, Rect? end) =>
      MaterialRectCenterArcTween(begin: begin, end: end);

  final String tag;
  final IconData icon;
  final List<Color> colors;
  final double radius;
  final double cardRadius;
  final double detailRadius;
  final CreateRectTween createRectTween;

  @override
  Widget build(BuildContext context) => Hero(
        tag: tag,
        createRectTween: createRectTween,
        flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
          animation: animation,
          builder: (_, __) => HeroArtwork(
            icon: icon,
            colors: colors,
            radius: Tween(begin: cardRadius, end: detailRadius).transform(animation.value),
          ),
        ),
        child: HeroArtwork(icon: icon, colors: colors, radius: radius),
      );
}

// ── 1. Shared text ──────────────────────────────────────────────────────────

const _albumColors = [Color(0xFF7C3AED), Color(0xFFEC4899)];

class _SharedTextCard extends StatelessWidget {
  const _SharedTextCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(12),
          // Title below the artwork on both screens, so their paths never cross.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 140,
                width: double.infinity,
                child: _AlbumArt(radius: _AlbumArt.cardRadius),
              ),
              SizedBox(height: 12),
              _AlbumTitle(isLarge: false),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlbumArt extends StatelessWidget {
  const _AlbumArt({required this.radius});

  static const double cardRadius = 16;

  final double radius;

  @override
  Widget build(BuildContext context) => _ArtHero(
        tag: 'hero-album-art',
        icon: Icons.music_note_rounded,
        colors: _albumColors,
        radius: radius,
        cardRadius: cardRadius,
        createRectTween: heroStraightTween,
      );
}

class _AlbumTitle extends StatelessWidget {
  const _AlbumTitle({required this.isLarge});

  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final small = textTheme.titleMedium!;
    final large = textTheme.headlineLarge!.copyWith(fontWeight: FontWeight.w800);

    Widget text(TextStyle style) => Material(
          type: MaterialType.transparency,
          // The rect and the font size do not shrink in lockstep: scale instead of wrapping.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('Giai điệu đêm', maxLines: 1, softWrap: false, style: style),
          ),
        );

    return Hero(
      tag: 'hero-album-title',
      createRectTween: heroStraightTween,
      flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
        animation: animation,
        builder: (_, __) => text(TextStyle.lerp(small, large, animation.value)!),
      ),
      child: text(isLarge ? large : small),
    );
  }
}

class _SharedTextDetail extends StatelessWidget {
  const _SharedTextDetail();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.45,
                child: const _AlbumArt(radius: heroDetailRadius),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _AlbumTitle(isLarge: true),
                    const SizedBox(height: 12),
                    HeroLateEntrance(
                      child: Text(
                        'Ảnh và tiêu đề bay theo hai đường riêng. Đoạn mô tả này không phải Hero, '
                        'nên chờ chúng gần tới nơi rồi mới hiện.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const HeroCloseButton(),
        ],
      ),
    );
  }
}

// ── 2. Drag to dismiss ──────────────────────────────────────────────────────

class _DragArt extends StatelessWidget {
  const _DragArt();

  @override
  Widget build(BuildContext context) => const _ArtHero(
        tag: 'hero-drag',
        icon: Icons.swipe_rounded,
        colors: [Color(0xFF0EA5E9), Color(0xFF6366F1)],
        radius: heroCardRadius,
        detailRadius: heroCardRadius,
      );
}

class _DragCard extends StatelessWidget {
  const _DragCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: const SizedBox(height: 160, width: double.infinity, child: _DragArt()),
      );
}

class _DragDetail extends StatefulWidget {
  const _DragDetail();

  @override
  State<_DragDetail> createState() => _DragDetailState();
}

class _DragDetailState extends State<_DragDetail> with SingleTickerProviderStateMixin {
  static const double _dismissDistance = 120;
  static const double _dismissVelocity = 800;

  /// Drag distance at which the backdrop is clear and the artwork smallest.
  static const double _fullDragDistance = 400;

  late final AnimationController _springBack = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  )..addListener(() => setState(() {
        _offset =
            Offset.lerp(_releasedAt, Offset.zero, Curves.easeOut.transform(_springBack.value))!;
      }));

  Offset _offset = Offset.zero;
  Offset _releasedAt = Offset.zero;
  bool _isClosing = false;

  @override
  void dispose() {
    _springBack.dispose();
    super.dispose();
  }

  void _onPanEnd(DragEndDetails details) {
    if (_isClosing) return;
    if (_offset.distance > _dismissDistance ||
        details.velocity.pixelsPerSecond.distance > _dismissVelocity) {
      _isClosing = true; // A second pop would close the screen below.
      Navigator.of(context).pop();
    } else {
      _releasedAt = _offset;
      _springBack.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_offset.distance / _fullDragDistance).clamp(0.0, 1.0);
    return Material(
      color: Colors.black.withValues(alpha: 0.9 * (1 - progress)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) => _springBack.stop(),
            onPanUpdate: (details) {
              if (!_isClosing) setState(() => _offset += details.delta);
            },
            onPanEnd: _onPanEnd,
            child: Center(
              child: Transform.translate(
                offset: _offset,
                child: Transform.scale(
                  scale: 1 - 0.4 * progress,
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: AspectRatio(aspectRatio: 1, child: _DragArt()),
                  ),
                ),
              ),
            ),
          ),
          const Align(alignment: Alignment.topLeft, child: HeroCloseButton()),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Kéo ảnh để đóng',
                  style: TextStyle(color: Colors.white.withValues(alpha: 1 - progress)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 3. Paging gallery ───────────────────────────────────────────────────────

const _photos = <(IconData, List<Color>)>[
  (Icons.wb_sunny_rounded, [Color(0xFFF59E0B), Color(0xFFEF4444)]),
  (Icons.water_rounded, [Color(0xFF0EA5E9), Color(0xFF2563EB)]),
  (Icons.forest_rounded, [Color(0xFF22C55E), Color(0xFF0F766E)]),
  (Icons.nightlight_round, [Color(0xFF6366F1), Color(0xFF1E1B4B)]),
  (Icons.local_florist_rounded, [Color(0xFFEC4899), Color(0xFFF97316)]),
  (Icons.ac_unit_rounded, [Color(0xFF67E8F9), Color(0xFF3B82F6)]),
];

class _PhotoHero extends StatelessWidget {
  const _PhotoHero({required this.index, required this.radius});

  static const double thumbRadius = 16;

  final int index;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final (icon, colors) = _photos[index];
    return _ArtHero(
      tag: 'hero-photo-$index',
      icon: icon,
      colors: colors,
      radius: radius,
      cardRadius: thumbRadius,
    );
  }
}

class _PagingStrip extends StatefulWidget {
  const _PagingStrip({required this.push});

  final void Function(WidgetBuilder builder) push;

  @override
  State<_PagingStrip> createState() => _PagingStripState();
}

class _PagingStripState extends State<_PagingStrip> {
  static const double _thumbSize = 96;
  static const double _gap = 12;

  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Keeps the viewed photo's thumbnail on screen, so the Hero has somewhere to land.
  void _reveal(int index) {
    final position = _scrollController.position;
    final centered = index * (_thumbSize + _gap) - (position.viewportDimension - _thumbSize) / 2;
    _scrollController.jumpTo(centered.clamp(0.0, position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _photos.length; i++)
            Padding(
              padding: EdgeInsets.only(right: i == _photos.length - 1 ? 0 : _gap),
              child: GestureDetector(
                onTap: () => widget.push((_) => _PagingDetail(initial: i, onPageChanged: _reveal)),
                child: SizedBox.square(
                  dimension: _thumbSize,
                  child: _PhotoHero(index: i, radius: _PhotoHero.thumbRadius),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PagingDetail extends StatefulWidget {
  const _PagingDetail({required this.initial, required this.onPageChanged});

  final int initial;
  final ValueChanged<int> onPageChanged;

  @override
  State<_PagingDetail> createState() => _PagingDetailState();
}

class _PagingDetailState extends State<_PagingDetail> {
  late final _pageController = PageController(initialPage: widget.initial);
  late int _page = widget.initial;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: _photos.length,
            onPageChanged: (page) {
              setState(() => _page = page);
              widget.onPageChanged(page);
            },
            itemBuilder: (_, index) => HeroMode(
              enabled: index == _page,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _PhotoHero(index: index, radius: heroDetailRadius),
                  ),
                ),
              ),
            ),
          ),
          const HeroCloseButton(),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '${_page + 1} / ${_photos.length}',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 4. Container transform ──────────────────────────────────────────────────

/// The whole card (closed) or the whole page (open) as one Hero.
class _ContainerHero extends StatelessWidget {
  const _ContainerHero({required this.closedSize, required this.isOpen});

  static const double closedHeight = 200;

  final Size closedSize;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final openSize = MediaQuery.sizeOf(context);
    return Hero(
      tag: 'hero-container',
      createRectTween: heroStraightTween,
      flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
        animation: animation,
        builder: (_, __) {
          final t = animation.value;
          return _ContainerSurface(
            radius: heroCardRadius * (1 - t),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _layer(closedSize, 1 - const Interval(0, 0.4).transform(t), const _ClosedContent()),
                _layer(openSize, const Interval(0.3, 0.8).transform(t), const _OpenContent()),
              ],
            ),
          );
        },
      ),
      child: _ContainerSurface(
        radius: isOpen ? 0 : heroCardRadius,
        child: isOpen ? const _OpenContent() : const _ClosedContent(),
      ),
    );
  }

  /// Lays [child] out once at its final [size] and scales it, so text never re-wraps mid-flight.
  Widget _layer(Size size, double opacity, Widget child) => Opacity(
        opacity: opacity,
        child: FittedBox(
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          child: SizedBox.fromSize(size: size, child: child),
        ),
      );
}

class _ContainerSurface extends StatelessWidget {
  const _ContainerSurface({required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
}

const _tripArt = HeroArtwork(
  icon: Icons.flight_takeoff_rounded,
  colors: [Color(0xFF14B8A6), Color(0xFF2563EB)],
  radius: 0,
);

class _ClosedContent extends StatelessWidget {
  const _ClosedContent();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Expanded(child: _tripArt),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Đà Lạt 3 ngày 2 đêm',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _OpenContent extends StatelessWidget {
  const _OpenContent();

  static const _days = [
    ('Ngày 1', 'Hồ Xuân Hương, chợ đêm'),
    ('Ngày 2', 'Đồi chè Cầu Đất, săn mây'),
    ('Ngày 3', 'Vườn hoa, cà phê, về nhà'),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Stack(
      children: [
        // Not primary: the page and its flight copy exist at the same time.
        ListView(
          primary: false,
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            const SizedBox(height: 300, child: _tripArt),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Text(
                'Đà Lạt 3 ngày 2 đêm',
                style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            for (final (day, plan) in _days)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: const Icon(Icons.place_outlined),
                title: Text(day),
                subtitle: Text(plan),
              ),
          ],
        ),
        const HeroCloseButton(),
      ],
    );
  }
}
