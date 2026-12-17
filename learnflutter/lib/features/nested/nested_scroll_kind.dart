import 'package:flutter/material.dart';
import 'package:learnflutter/features/nested/widgets/basic_nested.dart';
import 'package:learnflutter/features/nested/widgets/header_visuals.dart';
import 'package:learnflutter/features/nested/widgets/linked_scrolls.dart';
import 'package:learnflutter/features/nested/widgets/nested_header_view.dart';

enum NestedScrollGroup {
  basic('Cơ bản'),
  header('Đầu trang biến hình'),
  linked('Vùng cuộn phối hợp');

  const NestedScrollGroup(this.title);

  final String title;
}

enum NestedScrollKind {
  floating('Thanh nổi', 'Cuộn xuống thì ẩn, kéo lên là hiện', Icons.unfold_more_rounded,
      NestedScrollGroup.basic, FloatingBarDemo()),
  tabs('Tab ghim', 'Mỗi tab nhớ vị trí cuộn riêng', Icons.tab_rounded, NestedScrollGroup.basic,
      PinnedTabsDemo()),

  cover('Ảnh bìa', 'Kéo xuống để phóng, cuộn lên để ảnh đại diện bay', Icons.portrait_rounded,
      NestedScrollGroup.header, NestedHeaderView(builder: coverHeader)),
  sunset('Hoàng hôn', 'Mặt trời lặn sau ba lớp núi', Icons.wb_twilight_rounded,
      NestedScrollGroup.header, NestedHeaderView(builder: sunsetHeader)),
  liquid('Giọt nước', 'Kéo xuống để mép dưới chảy dài', Icons.water_drop_rounded,
      NestedScrollGroup.header, NestedHeaderView(builder: liquidHeader)),
  wallet('Ví thẻ', 'Thẻ xoè ra rồi gom vào góc', Icons.credit_card_rounded,
      NestedScrollGroup.header, NestedHeaderView(builder: walletHeader)),
  player('Đĩa nhạc', 'Đĩa than lăn lên thanh trên', Icons.album_rounded, NestedScrollGroup.header,
      NestedHeaderView(builder: playerHeader)),
  fold('Gấp bản đồ', 'Bản đồ giấy gấp lại như đàn xếp', Icons.map_rounded, NestedScrollGroup.header,
      NestedHeaderView(builder: foldHeader)),

  handover('Chuyền tay', 'Hết danh sách thì lật trang, không cần nhấc tay', Icons.swipe_up_rounded,
      NestedScrollGroup.linked, HandoverDemo()),
  opposite('Hai cột ngược chiều', 'Kéo một cột, cột kia chạy ngược', Icons.swap_vert_rounded,
      NestedScrollGroup.linked, OppositeColumnsDemo()),
  table('Bảng ghim hai chiều', 'Cuộn ngang dọc, tiêu đề vẫn ở lại', Icons.table_chart_rounded,
      NestedScrollGroup.linked, FrozenTableDemo()),
  sheet('Tấm trượt', 'Kéo tấm lên hết rồi mới cuộn danh sách', Icons.vertical_split_rounded,
      NestedScrollGroup.linked, SheetDemo());

  const NestedScrollKind(this.title, this.hint, this.icon, this.group, this.page);

  final String title;
  final String hint;
  final IconData icon;
  final NestedScrollGroup group;
  final Widget page;
}
