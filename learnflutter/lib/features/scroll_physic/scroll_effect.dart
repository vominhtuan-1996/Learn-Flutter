import 'package:flutter/material.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/advanced_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/always_bounce_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/no_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/nobounce_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/reversed_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/rubber_band_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/rubber_spring_back_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/slow_down_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/snapping_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/widgets/item_effects.dart';

enum ScrollEffectGroup {
  basic('Cơ bản'),
  physics('Vật lý nâng cao'),
  visual('Hiệu ứng hình');

  const ScrollEffectGroup(this.title);

  final String title;
}

enum ScrollEffect {
  alwaysBounce('Luôn nảy', 'Nảy cả khi danh sách ngắn', Icons.swap_vert_rounded),
  locked('Khoá cuộn', 'Không cuộn được', Icons.lock_rounded),
  noBounce('Không nảy', 'Dừng cứng ở hai đầu', Icons.vertical_align_center_rounded),
  reversed('Cuộn ngược', 'Đi ngược chiều ngón tay', Icons.sync_alt_rounded),
  rubberBand('Dây cao su', 'Kéo quá đầu thấy căng tay', Icons.linear_scale_rounded),
  slow('Chậm lại', 'Chậm 3 lần, cả khi vuốt', Icons.slow_motion_video_rounded),
  snap('Bám ô', 'Luôn dừng đúng một thẻ', Icons.grid_goldenratio_rounded),
  springBack('Lò xo', 'Kéo quá đầu rồi thả để thấy rung', Icons.waves_rounded),

  oneItem('Mỗi lần một thẻ', 'Vuốt mạnh mấy cũng chỉ đi một thẻ', Icons.looks_one_rounded,
      group: ScrollEffectGroup.physics),
  pinball('Bi lăn', 'Gần như không ma sát, đập hai đầu thì bật lại', Icons.sports_baseball_rounded,
      group: ScrollEffectGroup.physics),
  honey('Mật ong', 'Đặc quánh, thả tay là dừng', Icons.opacity_rounded,
      group: ScrollEffectGroup.physics),
  gravity('Trọng lực', 'Rơi xuống đáy và nảy, hất ngược lên để xem đầu', Icons.south_rounded,
      group: ScrollEffectGroup.physics),
  turbo('Tăng tốc', 'Vuốt liên tiếp để cộng dồn tốc độ', Icons.speed_rounded,
      group: ScrollEffectGroup.physics),
  oneWay('Một chiều', 'Chỉ đi tới, không quay lại', Icons.arrow_upward_rounded,
      group: ScrollEffectGroup.physics),
  tether('Dây buộc', 'Thả tay là bị kéo về đầu', Icons.cable_rounded,
      group: ScrollEffectGroup.physics),
  magnet('Nam châm', 'Kéo chậm để thấy từng thẻ hút lại', Icons.attractions_rounded,
      group: ScrollEffectGroup.physics),
  roulette('Vòng quay', 'Vuốt mạnh, chờ nó dừng ở một thẻ', Icons.casino_rounded,
      group: ScrollEffectGroup.physics),
  pendulum('Con lắc', 'Lắc qua lắc lại rồi mới đứng yên', Icons.vibration_rounded,
      group: ScrollEffectGroup.physics),

  jelly('Thạch', 'Vuốt nhanh để thẻ méo đi', Icons.bubble_chart_rounded,
      effect: jellyEffect, group: ScrollEffectGroup.visual),
  wheel('Trống quay 3D', 'Danh sách quấn quanh hình trụ', Icons.sync_rounded,
      effect: wheelEffect, group: ScrollEffectGroup.visual),
  stack('Xếp chồng', 'Thẻ dừng ở trên, thẻ sau trượt đè lên', Icons.layers_rounded,
      effect: stackEffect, group: ScrollEffectGroup.visual),
  wave('Sóng', 'Sóng chạy ngang qua danh sách', Icons.water_rounded,
      effect: waveEffect, group: ScrollEffectGroup.visual),
  domino('Domino', 'Từng thẻ dựng lên từ mép dưới', Icons.view_day_rounded,
      effect: dominoEffect, group: ScrollEffectGroup.visual),
  lens('Kính lúp', 'Thẻ ở giữa phóng to', Icons.search_rounded,
      effect: lensEffect, group: ScrollEffectGroup.visual),
  smear('Nhoè tốc độ', 'Vuốt càng nhanh càng nhoè', Icons.blur_on_rounded,
      effect: smearEffect, group: ScrollEffectGroup.visual),
  message('Lò xo iMessage', 'Thẻ xa ngón tay đi theo sau', Icons.chat_bubble_rounded,
      effect: messageEffect, group: ScrollEffectGroup.visual),
  blackHole('Hố đen', 'Cuộn lên để thẻ bị hút vào', Icons.cyclone_rounded,
      effect: blackHoleEffect, group: ScrollEffectGroup.visual),
  helix('Xoắn ốc', 'Thẻ leo cầu thang xoắn', Icons.stairs_rounded,
      effect: helixEffect, group: ScrollEffectGroup.visual);

  const ScrollEffect(
    this.title,
    this.hint,
    this.icon, {
    this.effect,
    this.group = ScrollEffectGroup.basic,
  });

  final String title;

  /// What to do or look for.
  final String hint;
  final IconData icon;
  final ItemEffect? effect;
  final ScrollEffectGroup group;

  /// Stops on items, so each one passing by can be felt.
  bool get ticks =>
      switch (this) { snap || oneItem || magnet || roulette || pendulum => true, _ => false };

  ScrollPhysics physicsFor(double itemExtent) => switch (this) {
        alwaysBounce => const AlwaysBounceScrollPhysics(),
        locked => const NoScrollPhysics(),
        noBounce => const NoBounceScrollPhysics(),
        reversed => const ReversedScrollPhysics(),
        rubberBand => const RubberBandScrollPhysics(),
        slow => const SlowDownScrollPhysics(),
        snap => SnappingScrollPhysics(itemDimension: itemExtent),
        springBack => const RubberSpringBackPhysics(),
        oneItem => OneItemScrollPhysics(itemExtent: itemExtent),
        pinball => const PinballScrollPhysics(),
        honey => const HoneyScrollPhysics(),
        gravity => const GravityScrollPhysics(),
        turbo => const TurboScrollPhysics(),
        oneWay => const OneWayScrollPhysics(),
        tether => const TetherScrollPhysics(),
        magnet => MagnetScrollPhysics(itemDimension: itemExtent),
        roulette => RouletteScrollPhysics(itemExtent: itemExtent),
        pendulum => PendulumScrollPhysics(itemExtent: itemExtent),
        // The visual effects need room past the edges on every platform.
        _ => const BouncingScrollPhysics(),
      };
}
