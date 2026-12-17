import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_shared.dart';
import 'package:learnflutter/core/animation/hero_animation/warp_route.dart';

/// Transitions where the whole screen takes part, while the Hero flies above the effect.
class HeroSurrealScreen extends StatefulWidget {
  const HeroSurrealScreen({super.key});

  @override
  State<HeroSurrealScreen> createState() => _HeroSurrealScreenState();
}

class _HeroSurrealScreenState extends State<HeroSurrealScreen> {
  static const int _milliseconds = 1400;

  final _screenKey = GlobalKey();
  final _programs = <WarpEffect, ui.FragmentProgram>{};
  bool _slowMotion = false;

  @override
  void initState() {
    super.initState();
    WarpEffect.values.forEach(_load);
  }

  Future<void> _load(WarpEffect effect) async {
    try {
      _programs[effect] = await ui.FragmentProgram.fromAsset(effect.asset);
    } catch (error) {
      // _openWarp falls back to a plain fade.
      debugPrint('Could not load ${effect.asset}: $error');
    }
  }

  Duration get _duration => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: _slowMotion ? _milliseconds * 5 : _milliseconds);

  RenderRepaintBoundary get _screen =>
      _screenKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;

  Rect _rectOf(BuildContext source) {
    final box = source.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero, ancestor: _screen) & box.size;
  }

  void _openWarp(
    BuildContext source,
    WarpEffect effect,
    Widget page, {
    Offset Function(BuildContext context)? destination,
  }) {
    final program = _programs[effect];
    if (program == null) {
      Navigator.of(context).push(heroRoute(context, builder: (_) => page));
      return;
    }
    final origin = _rectOf(source).center;
    Navigator.of(context).push(WarpRoute(
      builder: (_) => page,
      program: program,
      screen: _screen.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context)),
      screenSize: _screen.size,
      duration: _duration,
      // With a destination the effect follows the Hero.
      centerAt: (context, t) =>
          destination == null ? origin : Offset.lerp(origin, destination(context), t)!,
    ));
  }

  void _openGenie(BuildContext source) => Navigator.of(context).push(GenieRoute(
        builder: (_) => const _GenieDetail(),
        origin: _rectOf(source),
        duration: _duration * 0.6,
      ));

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: _screenKey,
      child: Scaffold(
        appBar: AppBar(title: const Text('Hero siêu thực')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            children: [
              HeroSlowMotionTile(
                value: _slowMotion,
                onChanged: (value) => setState(() => _slowMotion = value),
              ),
              HeroSection(
                title: '1. Hố đen',
                description: 'Cả màn hình bị xoắn và hút vào hố đen, để lộ màn mới phía sau. Hố '
                    'đen là Hero, còn vùng xoắn là fragment shader bám theo tâm của nó.',
                child: Center(
                  child: _Trigger(
                    onTap: (source) => _openWarp(
                      source,
                      WarpEffect.blackHole,
                      const _BlackHoleDetail(),
                      destination: _BlackHoleDetail.centerOf,
                    ),
                    child: const SizedBox.square(dimension: 120, child: _BlackHole()),
                  ),
                ),
              ),
              HeroSection(
                title: '2. Giấy cháy',
                description: 'Lửa bén từ chỗ bạn chạm và đốt thủng màn cũ. Riêng tấm ảnh không '
                    'cháy vì nó là Hero, bay phía trên đám lửa.',
                child: _Trigger(
                  onTap: (source) => _openWarp(source, WarpEffect.burn, const _BurnDetail()),
                  child: const SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: _Photo(_Photo.fire),
                  ),
                ),
              ),
              HeroSection(
                title: '3. Sóng nước',
                description: 'Giọt nước rơi xuống, sóng lan ra bẻ cong chữ và tách màu ánh sáng. '
                    'Sóng đi tới đâu, màn mới hiện ra tới đó.',
                child: _Trigger(
                  onTap: (source) => _openWarp(source, WarpEffect.water, const _WaterDetail()),
                  child: const SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: _Photo(_Photo.water),
                  ),
                ),
              ),
              HeroSection(
                title: '4. Thần đèn',
                description: 'Cả trang chui ra từ cây đèn như tấm vải, đóng lại thì bị hút vào. '
                    'Trang được chụp thành ảnh, dán lên lưới 768 tam giác rồi kéo từng hàng.',
                child: Center(
                  child: _Trigger(
                    onTap: _openGenie,
                    child: const SizedBox.square(
                      dimension: 88,
                      child: HeroArtwork(
                        icon: Icons.auto_awesome_rounded,
                        colors: _GenieDetail.colors,
                        radius: heroCardRadius,
                      ),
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

/// Reports the context of the tapped widget, so the effect can start from its position.
class _Trigger extends StatelessWidget {
  const _Trigger({required this.onTap, required this.child});

  final ValueChanged<BuildContext> onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(onTap: () => onTap(context), child: child);
}

class _BlackHole extends StatelessWidget {
  const _BlackHole();

  @override
  Widget build(BuildContext context) => Hero(
        tag: 'hero-black-hole',
        createRectTween: heroStraightTween,
        child: LayoutBuilder(
          builder: (_, constraints) {
            final size = constraints.biggest.shortestSide;
            return Padding(
              padding: EdgeInsets.all(size * 0.16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black,
                  border: Border.all(color: const Color(0xFFFFD9A0), width: size * 0.02),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF8A1F),
                      blurRadius: size * 0.16,
                      spreadRadius: size * 0.03,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
}

class _BlackHoleDetail extends StatelessWidget {
  const _BlackHoleDetail();

  static const double _size = 220;

  /// Where the black hole comes to rest, matching the layout of [HeroDetailPage].
  static Offset centerOf(BuildContext context) => Offset(
        MediaQuery.sizeOf(context).width / 2,
        MediaQuery.paddingOf(context).top + HeroDetailPage.topPadding + _size / 2,
      );

  @override
  Widget build(BuildContext context) => const HeroDetailPage(
        title: 'Bên kia hố đen',
        description: 'Trước khi chuyển màn, màn cũ được chụp thành ảnh. Với mỗi điểm ảnh, shader '
            'tính xem nó nên lấy màu ở đâu trên ảnh cũ: càng gần tâm thì càng xoắn mạnh.',
        child: Center(child: SizedBox.square(dimension: _size, child: _BlackHole())),
      );
}

class _Photo extends StatelessWidget {
  const _Photo(this.look);

  static const fire = (
    Icons.local_fire_department_rounded,
    [Color(0xFFFBBF24), Color(0xFFDC2626)],
  );
  static const water = (Icons.water_drop_rounded, [Color(0xFF67E8F9), Color(0xFF2563EB)]);

  final (IconData, List<Color>) look;

  @override
  Widget build(BuildContext context) {
    final (icon, colors) = look;
    return Hero(
      tag: 'hero-surreal-$icon',
      createRectTween: heroStraightTween,
      child: HeroArtwork(icon: icon, colors: colors, radius: heroCardRadius),
    );
  }
}

class _BurnDetail extends StatelessWidget {
  const _BurnDetail();

  @override
  Widget build(BuildContext context) => const HeroDetailPage(
        title: 'Thứ còn lại sau lửa',
        description: 'Noise quyết định chỗ nào cháy trước nên mép cháy lởm chởm như thật. Đóng màn '
            'này, thời gian chạy ngược và tờ giấy lành lại.',
        child: SizedBox(height: 280, child: _Photo(_Photo.fire)),
      );
}

class _WaterDetail extends StatelessWidget {
  const _WaterDetail();

  @override
  Widget build(BuildContext context) => const HeroDetailPage(
        title: 'Dưới mặt nước',
        description: 'Ba kênh đỏ, lục, lam bị bẻ lệch khác nhau nên mép sóng có viền màu, giống '
            'ánh sáng đi qua nước.',
        child: SizedBox(height: 280, child: _Photo(_Photo.water)),
      );
}

class _GenieDetail extends StatelessWidget {
  const _GenieDetail();

  static const colors = [Color(0xFFC084FC), Color(0xFF4F46E5)];

  @override
  Widget build(BuildContext context) => HeroDetailPage(
        title: 'Ba điều ước',
        // The page is frozen into a picture on its first frame, so the text must already be there.
        delaysText: false,
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        description: 'Hiệu ứng này không dùng Hero: SnapshotWidget chụp trang, drawVertices vẽ '
            'trang lên lưới. Hàng gần cây đèn bị hút trước nên tạo thành cái phễu.',
        child: const SizedBox(
          height: 280,
          child: HeroArtwork(
            icon: Icons.auto_awesome_rounded,
            colors: colors,
            radius: heroCardRadius,
          ),
        ),
      );
}
