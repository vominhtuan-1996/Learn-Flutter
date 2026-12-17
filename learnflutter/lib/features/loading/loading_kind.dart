import 'package:learnflutter/features/loading/widgets/loader_paints.dart';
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
  beads('Vòng hạt', beadsProgress, hasProgress: true);

  const LoaderKind(this.title, this.paint, {this.hasProgress = false});

  final String title;
  final LoaderPaint paint;

  /// Shows how much is done, rather than only that something is going on.
  final bool hasProgress;
}
