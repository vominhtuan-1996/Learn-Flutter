import 'package:flutter/material.dart';

const double _cardRadius = 24;
const double _detailRadius = 40;

class _Lesson {
  const _Lesson(this.title, this.summary, this.detail, this.code, this.icon, this.colors);

  final String title;
  final String summary;
  final String detail;
  final String code;
  final IconData icon;
  final List<Color> colors;

  String get tag => 'hero-lesson-$title';
}

const _lessons = [
  _Lesson(
    'Cùng tag',
    'Nối hai widget',
    'Hai màn cùng có một Hero với tag giống nhau. Khi chuyển màn, Flutter đo vị trí đầu và cuối, '
        'rồi cho widget bay giữa hai vị trí đó trên lớp Overlay. Trong một màn, mỗi tag chỉ được dùng một lần.',
    "Hero(\n  tag: 'photo-42',\n  child: Photo(),\n)",
    Icons.link_rounded,
    [Color(0xFF6366F1), Color(0xFFA855F7)],
  ),
  _Lesson(
    'Bay theo cung',
    'createRectTween',
    'Mặc định trên MaterialApp, các góc của Hero đi theo cung tròn. MaterialRectCenterArcTween cho phần tâm '
        'đi theo cung, còn kích thước đổi đều, nên hình không bị méo giữa đường.',
    'createRectTween: (begin, end) =>\n  MaterialRectCenterArcTween(\n    begin: begin, end: end)',
    Icons.route_rounded,
    [Color(0xFF0EA5E9), Color(0xFF22D3EE)],
  ),
  _Lesson(
    'Bo góc mượt',
    'flightShuttleBuilder',
    'Hero chỉ tự nội suy vị trí và kích thước. Bo góc hay màu sẽ đổi đột ngột nếu hai màn khác nhau. '
        'flightShuttleBuilder vẽ widget trong lúc bay, nhờ đó bo góc chuyển dần theo animation.',
    'BorderRadius.lerp(\n  cardRadius,\n  detailRadius,\n  animation.value)',
    Icons.rounded_corner_rounded,
    [Color(0xFFF97316), Color(0xFFF43F5E)],
  ),
  _Lesson(
    'Chữ vào sau',
    'Interval',
    'Nếu mọi thứ cùng chuyển động, mắt không biết nhìn vào đâu. Phần chữ chờ Hero bay gần tới nơi '
        'rồi mới hiện dần và trượt nhẹ lên.',
    'CurvedAnimation(\n  parent: route.animation,\n  curve: Interval(0.45, 1))',
    Icons.layers_rounded,
    [Color(0xFF10B981), Color(0xFF0D9488)],
  ),
];

/// Gallery of Hero lessons: tapping a card flies its artwork into the detail screen.
class HeroGalleryScreen extends StatefulWidget {
  const HeroGalleryScreen({super.key});

  @override
  State<HeroGalleryScreen> createState() => _HeroGalleryScreenState();
}

class _HeroGalleryScreenState extends State<HeroGalleryScreen> {
  static const _normal = Duration(milliseconds: 500);
  static const _slow = Duration(milliseconds: 2500);

  bool _slowMotion = false;

  void _open(_Lesson lesson) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _slowMotion
            ? _slow
            : _normal;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        pageBuilder: (_, __, ___) => _HeroDetailScreen(lesson: lesson),
        // Fade only: a sliding page would move the Hero's destination during the flight.
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hero Animation')),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SwitchListTile(
              title: const Text('Chuyển động chậm'),
              subtitle: const Text('Làm chậm 5 lần để nhìn rõ đường bay'),
              value: _slowMotion,
              onChanged: (value) => setState(() => _slowMotion = value),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 240,
                mainAxisExtent: 240,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: _lessons.length,
              itemBuilder: (_, index) =>
                  _LessonCard(lesson: _lessons[index], onTap: () => _open(_lessons[index])),
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson, required this.onTap});

  final _Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _LessonHero(lesson: lesson, radius: _cardRadius)),
            const SizedBox(height: 10),
            Text(
              lesson.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              lesson.summary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroDetailScreen extends StatelessWidget {
  const _HeroDetailScreen({required this.lesson});

  final _Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.45,
                child: _LessonHero(lesson: lesson, radius: _detailRadius),
              ),
              _LateEntrance(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.title,
                        style:
                            theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      Text(lesson.detail, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          lesson.code,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontFamilyFallback: const ['Menlo', 'Courier'],
                            fontSize: 13,
                            height: 1.5,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: IconButton.filled(
                tooltip: 'Đóng',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black38,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The shared element. Both screens build it, differing only in size and [radius].
class _LessonHero extends StatelessWidget {
  const _LessonHero({required this.lesson, required this.radius});

  final _Lesson lesson;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: lesson.tag,
      createRectTween: (begin, end) => MaterialRectCenterArcTween(begin: begin, end: end),
      // `animation` runs 0 -> 1 on push and 1 -> 0 on pop, so one lerp serves both directions.
      flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
        animation: animation,
        builder: (_, __) => _Artwork(
          lesson: lesson,
          radius: Tween(begin: _cardRadius, end: _detailRadius)
              .transform(Curves.fastOutSlowIn.transform(animation.value)),
        ),
      ),
      child: _Artwork(lesson: lesson, radius: radius),
    );
  }
}

/// Every part scales with the box, so nothing jumps while the Hero changes size.
class _Artwork extends StatelessWidget {
  const _Artwork({required this.lesson, required this.radius});

  final _Lesson lesson;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: lesson.colors,
          ),
        ),
        child: LayoutBuilder(
          builder: (_, constraints) {
            final side = constraints.biggest.shortestSide;
            return Stack(
              fit: StackFit.expand,
              children: [
                _bubble(const Alignment(1.4, -1.4), side * 0.9),
                _bubble(const Alignment(-1.5, 1.6), side * 0.7),
                Icon(lesson.icon, size: side * 0.4, color: Colors.white),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _bubble(Alignment alignment, double size) => Align(
        alignment: alignment,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white12),
        ),
      );
}

/// Fades and slides [child] in during the second half of the route transition.
class _LateEntrance extends StatelessWidget {
  const _LateEntrance({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = (ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation)
        .drive(CurveTween(curve: const Interval(0.45, 1, curve: Curves.easeOutCubic)));
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: animation.drive(Tween(begin: const Offset(0, 0.08), end: Offset.zero)),
        child: child,
      ),
    );
  }
}
