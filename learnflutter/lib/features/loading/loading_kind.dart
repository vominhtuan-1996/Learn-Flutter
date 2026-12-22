import 'package:learnflutter/features/loading/widgets/loader_paints.dart';
import 'package:learnflutter/features/loading/widgets/loader_paints_advanced.dart';
import 'package:learnflutter/features/loading/widgets/loader_shaders.dart';
import 'package:learnflutter/features/loading/widgets/reveal.dart';
import 'package:learnflutter/features/loading/widgets/shimmer_effects.dart';

enum ShimmerKind {
  sweep('Vệt sáng', sweepShimmer),
  pulse('Nhịp thở', pulseShimmer),
  aurora('Cực quang', auroraShimmer),
  bands('Sóng chéo', bandsShimmer),
  ripple('Gợn sóng', rippleShimmer, hint: 'Chạm để đổi tâm sóng'),
  torch('Đèn pin', torchShimmer, hint: 'Rê ngón tay để soi'),
  scanner('Tia quét', scannerShimmer),
  radar('Ra đa', radarShimmer),
  water('Dâng nước', waterShimmer),
  stars('Ánh sao', starsShimmer);

  const ShimmerKind(this.title, this.effect, {this.hint = 'Bấm Tải xong để xem nội dung hiện ra'});

  final String title;
  final ShimmerPaint effect;
  final String hint;
}

enum RevealKind {
  circle('Vòng tròn', circleReveal),
  mosaic('Ô vuông', mosaicReveal),
  melt('Chảy xuống', meltReveal);

  const RevealKind(this.title, this.shape);

  final String title;
  final RevealShape shape;
}

enum LoaderKind {
  gooey('Giọt dính', gooeyLoader),
  atom('Nguyên tử', atomLoader),
  infinity('Vô cực', infinityLoader),
  morph('Biến hình', morphLoader),
  cradle('Con lắc Newton', cradleLoader),
  hourglass('Đồng hồ cát', hourglassLoader),
  cubes('Sóng khối', cubesLoader),
  galaxy('Thiên hà', galaxyLoader),
  liquid('Bình nước', liquidProgress, hasProgress: true),
  button('Nút tải', buttonProgress, hasProgress: true),
  beads('Vòng hạt', beadsProgress, hasProgress: true),
  dna('Xoắn kép DNA', dnaLoader, isAdvanced: true),
  sphere('Cầu hạt 3D', sphereLoader, isAdvanced: true),
  tesseract('Siêu khối', tesseractLoader, isAdvanced: true),
  vortex('Lỗ đen', vortexLoader, isAdvanced: true),
  pendulum('Sóng con lắc', pendulumWaveLoader, isAdvanced: true),
  equalizer('Sóng nhạc', equalizerLoader, isAdvanced: true),
  spirograph('Spirograph', spirographLoader, isAdvanced: true),
  battery('Pin sạc', batteryProgress, hasProgress: true, isAdvanced: true),
  gauge('Đồng hồ tốc độ', gaugeProgress, hasProgress: true, isAdvanced: true);

  const LoaderKind(this.title, this.paint, {this.hasProgress = false, this.isAdvanced = false});

  final String title;
  final LoaderPaint paint;

  /// Shows how much is done, rather than only that something is going on.
  final bool hasProgress;

  /// Nhóm "Nâng cao": 3D, hạt, sóng.
  final bool isAdvanced;
}

/// Loader chạy bằng fragment shader trên GPU — tách enum riêng vì hàm vẽ được tạo lúc chạy.
enum GpuLoaderKind {
  torus('Vòng xuyến 3D', 'shaders/loaders/torus.frag'),
  liquidMetal('Giọt lỏng (dialog)', 'shaders/liquid_loader.frag'),
  plasma('Cầu plasma', 'shaders/loaders/plasma_orb.frag'),
  tunnel('Đường hầm neon', 'shaders/loaders/neon_tunnel.frag'),
  kaleidoscope('Kính vạn hoa', 'shaders/loaders/kaleidoscope.frag'),
  fireRing('Vòng lửa', 'shaders/loaders/fire_ring.frag', hasProgress: true);

  const GpuLoaderKind(this.title, this.asset, {this.hasProgress = false});

  final String title;
  final String asset;
  final bool hasProgress;

  LoaderPaint get paint => _paints[index];
  static final _paints = [
    for (final k in values)
      k == liquidMetal ? liquidLoaderPaint : shaderLoader(k.asset, showPercent: k.hasProgress),
  ];
}
