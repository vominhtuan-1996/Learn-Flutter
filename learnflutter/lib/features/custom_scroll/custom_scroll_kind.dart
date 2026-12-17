import 'package:flutter/material.dart';
import 'package:learnflutter/features/custom_scroll/widgets/basic_slivers.dart';
import 'package:learnflutter/features/custom_scroll/widgets/pinned_scene.dart';
import 'package:learnflutter/features/custom_scroll/widgets/scenes.dart';

enum CustomScrollKind {
  shrinking('Đầu trang co lại', 'Tiêu đề lớn thu về thanh công cụ', Icons.compress_rounded,
      slivers: shrinkingHeader),
  sticky('Tiêu đề dính', 'Nhóm sau đẩy tiêu đề nhóm trước', Icons.push_pin_rounded,
      slivers: stickyGroups),
  mixed('Trộn nhiều kiểu', 'Hàng ngang, lưới và danh sách cuộn chung', Icons.dashboard_rounded,
      slivers: mixedSlivers),

  sideways('Cuộn dọc đi ngang', 'Kéo xuống, tranh chạy sang bên', Icons.swipe_left_rounded,
      scene: sidewaysScene),
  deck('Bộ bài bay', 'Từng lá bị hất khỏi chồng', Icons.style_rounded, scene: deckScene),
  cube('Khối hộp 3D', 'Mỗi trang là một mặt hộp', Icons.view_in_ar_rounded, scene: cubeScene),
  wipe('Mở vòng tròn', 'Cảnh sau nở ra từ một góc', Icons.motion_photos_on_rounded,
      scene: wipeScene),
  words('Chữ sáng dần', 'Từng chữ sáng theo ngón tay', Icons.format_quote_rounded,
      scene: wordsScene),
  explode('Tháo rời điện thoại', 'Các lớp tách ra rồi ráp lại', Icons.phonelink_setup_rounded,
      scene: explodeScene),
  keyhole('Chui qua lỗ khoá', 'Lao qua cánh cửa vào khu vườn', Icons.key_rounded,
      scene: keyholeScene),
  tunnel('Đường hầm', 'Bay xuyên qua các khung sáng', Icons.blur_circular_rounded,
      scene: tunnelScene),
  journey('Hành trình', 'Con đường tự vẽ, địa danh hiện dần', Icons.route_rounded,
      scene: journeyScene),
  particles('Hạt hội tụ', '1.400 hạt thành cầu, vòng, trái tim', Icons.grain_rounded,
      scene: particlesScene);

  const CustomScrollKind(this.title, this.hint, this.icon, {this.slivers, this.scene})
      : assert((slivers == null) != (scene == null));

  final String title;
  final String hint;
  final IconData icon;

  /// The content of a basic demo.
  final List<Widget> Function(BuildContext context)? slivers;

  /// The scene of an advanced demo, played by scrolling.
  final SceneBuilder? scene;

  bool get isAdvanced => scene != null;
}
