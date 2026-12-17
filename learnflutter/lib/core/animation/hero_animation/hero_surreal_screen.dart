import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_shared.dart';
import 'package:learnflutter/core/animation/hero_animation/warp_painters.dart';
import 'package:learnflutter/core/animation/hero_animation/warp_route.dart';

enum _Shader {
  blackHole('shaders/black_hole.frag'),
  burn('shaders/burn.frag'),
  water('shaders/water_ripple.frag'),
  pageCurl('shaders/page_curl.frag'),
  hyperspace('shaders/hyperspace.frag');

  const _Shader(this.asset);

  final String asset;
}

typedef _PainterFactory = WarpPainter Function(ui.Image screen, Offset center, double progress);

/// Transitions where the whole screen takes part, while the Hero flies above the effect.
class HeroSurrealScreen extends StatefulWidget {
  const HeroSurrealScreen({super.key});

  @override
  State<HeroSurrealScreen> createState() => _HeroSurrealScreenState();
}

class _HeroSurrealScreenState extends State<HeroSurrealScreen> {
  static const int _milliseconds = 1400;

  final _screenKey = GlobalKey();
  final _programs = <_Shader, ui.FragmentProgram>{};
  bool _slowMotion = false;

  @override
  void initState() {
    super.initState();
    _Shader.values.forEach(_load);
  }

  Future<void> _load(_Shader shader) async {
    try {
      _programs[shader] = await ui.FragmentProgram.fromAsset(shader.asset);
    } catch (error) {
      // _openShader falls back to a plain fade.
      debugPrint('Could not load ${shader.asset}: $error');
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

  void _openShader(
    BuildContext source,
    _Shader shader,
    Widget page, {
    Offset Function(BuildContext context)? destination,
  }) {
    final program = _programs[shader];
    if (program == null) {
      Navigator.of(context).push(heroRoute(context, builder: (_) => page));
      return;
    }
    _openWarp(
      source,
      page,
      (screen, center, progress) => ShaderWarpPainter(
        program: program,
        screen: screen,
        center: center,
        progress: progress,
      ),
      destination: destination,
    );
  }

  void _openWarp(
    BuildContext source,
    Widget page,
    _PainterFactory painterFor, {
    Offset Function(BuildContext context)? destination,
  }) {
    final origin = _rectOf(source).center;
    final screen = _screen.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
    Navigator.of(context).push(WarpRoute(
      builder: (_) => page,
      painterFor: (center, progress) => painterFor(screen, center, progress),
      screen: screen,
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
                    onTap: (source) => _openShader(
                      source,
                      _Shader.blackHole,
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
                  onTap: (source) => _openShader(
                      source,
                      _Shader.burn,
                      const _PhotoDetail(
                        look: _Photo.fire,
                        title: 'Thứ còn lại sau lửa',
                        description:
                            'Noise quyết định chỗ nào cháy trước nên mép cháy lởm chởm như thật. Đóng màn '
                            'này, thời gian chạy ngược và tờ giấy lành lại.',
                      )),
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
                  onTap: (source) => _openShader(
                      source,
                      _Shader.water,
                      const _PhotoDetail(
                        look: _Photo.water,
                        title: 'Dưới mặt nước',
                        description:
                            'Ba kênh đỏ, lục, lam bị bẻ lệch khác nhau nên mép sóng có viền màu, giống '
                            'ánh sáng đi qua nước.',
                      )),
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
              HeroSection(
                title: '5. Kính vỡ',
                description:
                    'Cú chạm làm màn hình nứt như mạng nhện, rồi 112 mảnh kính xoay 3D và rơi xuống. Mỗi mảnh vẫn in đúng phần giao diện cũ.',
                child: _Trigger(
                  onTap: (source) => _openWarp(
                    source,
                    const _PhotoDetail(
                      look: _Photo.glass,
                      title: 'Sau lớp kính',
                      description:
                          'Mỗi mảnh là hai tam giác dán ảnh màn cũ, tự tính phép xoay và phối cảnh. Trọng lực là quãng rơi tăng theo bình phương thời gian.',
                    ),
                    (screen, center, progress) =>
                        GlassWarpPainter(screen: screen, center: center, progress: progress),
                  ),
                  child: const SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: _Photo(_Photo.glass),
                  ),
                ),
              ),
              HeroSection(
                title: '6. Tan thành bụi',
                description:
                    'Màn hình rã thành hàng nghìn hạt bụi và bị gió cuốn đi, bắt đầu từ chỗ bạn chạm.',
                child: _Trigger(
                  onTap: (source) => _openWarp(
                    source,
                    const _PhotoDetail(
                      look: _Photo.dust,
                      title: 'Bụi đã lắng',
                      description:
                          'Mọi hạt được gom vào một lần gọi drawVertices. Nhờ vậy vẽ 7000 hạt vẫn rẻ hơn nhiều so với 7000 widget.',
                    ),
                    (screen, center, progress) =>
                        DustWarpPainter(screen: screen, center: center, progress: progress),
                  ),
                  child: const SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: _Photo(_Photo.dust),
                  ),
                ),
              ),
              HeroSection(
                title: '7. Lật trang giấy',
                description:
                    'Màn cũ cuộn lên như một tờ giấy thật, thấy cả mặt sau in mờ và bóng đổ.',
                child: _Trigger(
                  onTap: (source) => _openShader(
                    source,
                    _Shader.pageCurl,
                    const _PhotoDetail(
                      look: _Photo.paper,
                      title: 'Trang kế tiếp',
                      description:
                          'Shader coi nếp gấp là một hình trụ lăn qua màn hình. Mỗi điểm ảnh được duỗi ngược từ mặt trụ về tờ giấy phẳng để lấy màu.',
                    ),
                  ),
                  child: const SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: _Photo(_Photo.paper),
                  ),
                ),
              ),
              HeroSection(
                title: '8. Nhảy siêu không gian',
                description:
                    'Giao diện bị kéo giãn thành vệt sáng, bay qua đường hầm sao rồi đáp xuống màn mới.',
                child: _Trigger(
                  onTap: (source) => _openShader(
                    source,
                    _Shader.hyperspace,
                    const _PhotoDetail(
                      look: _Photo.space,
                      title: 'Đã tới nơi',
                      description:
                          'Mỗi điểm ảnh lấy trung bình 20 mẫu dọc theo hướng bay, tạo ra vệt nhòe tốc độ. Các vì sao được sinh từ số ngẫu nhiên theo góc.',
                    ),
                  ),
                  child: const SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: _Photo(_Photo.space),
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
  static const glass = (Icons.broken_image_rounded, [Color(0xFF94A3B8), Color(0xFF334155)]);
  static const dust = (Icons.blur_on_rounded, [Color(0xFFFCD34D), Color(0xFF92400E)]);
  static const paper = (Icons.auto_stories_rounded, [Color(0xFFFDA4AF), Color(0xFF9F1239)]);
  static const space = (Icons.rocket_launch_rounded, [Color(0xFF818CF8), Color(0xFF1E1B4B)]);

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

class _PhotoDetail extends StatelessWidget {
  const _PhotoDetail({required this.look, required this.title, required this.description});

  final (IconData, List<Color>) look;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => HeroDetailPage(
        title: title,
        description: description,
        child: SizedBox(height: 280, child: _Photo(look)),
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
