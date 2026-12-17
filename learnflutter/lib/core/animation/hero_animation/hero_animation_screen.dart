import 'package:flutter/material.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_advanced_screen.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_shared.dart';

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
  bool _slowMotion = false;

  void _open(_Lesson lesson) {
    Navigator.of(context).push(heroRoute(
      context,
      slowMotion: _slowMotion,
      builder: (_) => _HeroDetailScreen(lesson: lesson),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hero Animation')),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: HeroSlowMotionTile(
              value: _slowMotion,
              onChanged: (value) => setState(() => _slowMotion = value),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              child: FilledButton.icon(
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('Xem kỹ thuật nâng cao'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const HeroAdvancedScreen()),
                ),
              ),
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
            Expanded(child: _LessonHero(lesson: lesson, radius: heroCardRadius)),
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
                child: _LessonHero(lesson: lesson, radius: heroDetailRadius),
              ),
              HeroLateEntrance(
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
          const HeroCloseButton(),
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
      // It already carries the flight's curve; easing it again would outrun the rect.
      flightShuttleBuilder: (_, animation, __, ___, ____) => AnimatedBuilder(
        animation: animation,
        builder: (_, __) => HeroArtwork(
          icon: lesson.icon,
          colors: lesson.colors,
          radius: Tween(begin: heroCardRadius, end: heroDetailRadius).transform(animation.value),
        ),
      ),
      child: HeroArtwork(icon: lesson.icon, colors: lesson.colors, radius: radius),
    );
  }
}
