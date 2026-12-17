import 'package:learnflutter/features/indicator/widgets/advanced_visuals.dart';
import 'package:learnflutter/features/indicator/widgets/indicator_visuals.dart';
import 'package:learnflutter/features/indicator/widgets/pull_indicator.dart';

enum IndicatorKind {
  dropWater('Giọt nước', 'Giọt rơi, gợn sóng', dropWaterVisual),
  iceCream('Cây kem', 'Kéo để xếp từng viên', iceCreamVisual, height: 120),
  arrowDown('Mũi tên', 'Lật khi đủ lực', arrowVisual),
  home('Ngôi nhà', 'Vẽ theo nét', homeVisual),
  lottie('Lottie', 'Tua theo tay kéo', lottieVisual, height: 100),
  fetchMore('Tải thêm', 'Kéo lên ở cuối', fetchMoreVisual, height: 64),
  rocket('Tên lửa', 'Bay qua bầu trời sao', rocketVisual, height: 120, isAdvanced: true),
  pacMan('Pac-Man', 'Ăn chấm, trốn ma', pacManVisual, height: 70, isAdvanced: true),
  strings('Dây đàn', 'Gảy rồi ngân vang', stringsVisual, height: 100, isAdvanced: true),
  lava('Đèn lava', 'Giọt dính vào nhau', lavaVisual, height: 110, isAdvanced: true),
  dna('Xoắn DNA', 'Xoay trong không gian 3D', dnaVisual, height: 100, isAdvanced: true),
  dayNight('Ngày và đêm', 'Mặt trời đuổi mặt trăng', dayNightVisual, height: 130, isAdvanced: true);

  const IndicatorKind(
    this.title,
    this.subtitle,
    this.visual, {
    this.height = 90,
    this.isAdvanced = false,
  });

  final String title;
  final String subtitle;
  final PullVisual visual;
  final double height;
  final bool isAdvanced;
}
