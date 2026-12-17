import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/navigation/sliver_appbar/sliver_app_menu.dart';
import 'package:learnflutter/shared/widgets/routes/route.dart';

/// [SliverAppMenu] filled with demos of this app: every item opens a real screen.
class SliverAppMenuScreen extends StatelessWidget {
  const SliverAppMenuScreen({super.key});

  static const _groups = <(String, Color, List<(IconData, String, String)>)>[
    (
      'Bản đồ',
      Color(0xFF0284C7),
      [
        (Icons.map_rounded, 'Bản đồ Việt Nam', Routes.mapScreen),
        (Icons.public_rounded, 'OpenStreetMap', Routes.flutterMapOsmScreen),
        (Icons.cloud_off_rounded, 'Bản đồ offline', Routes.offlineMbtilesMapScreen),
        (Icons.place_rounded, 'Marker tuỳ biến', Routes.googleMapCustomMarkers),
        (Icons.streetview_rounded, 'Street View', Routes.streetViewScreen),
      ]
    ),
    (
      'Camera',
      Color(0xFF059669),
      [
        (Icons.photo_camera_rounded, 'Chụp ảnh', Routes.cameraScreen),
        (Icons.straighten_rounded, 'Đo trên ảnh', Routes.photoMeasure),
        (Icons.center_focus_strong_rounded, 'Nhận diện vật thể', Routes.cameraObjectDetect),
        (Icons.threed_rotation_rounded, 'Ảnh 3D', Routes.photo3D),
        (Icons.view_in_ar_rounded, 'ARKit', Routes.arkit),
        (Icons.radar_rounded, 'Quét LiDAR', Routes.lidarScanner),
      ]
    ),
    (
      'Tài chính',
      Color(0xFFDC2626),
      [
        (Icons.account_balance_wallet_rounded, 'Thanh số dư', Routes.balanceBar),
        (Icons.bar_chart_rounded, 'Biểu đồ', Routes.chart),
        (Icons.pin_rounded, 'Định dạng số', Routes.numberFormatScreen),
        (Icons.style_rounded, 'Bộ thẻ', Routes.luxuryCardStackDemoScreen),
      ]
    ),
    (
      'Tệp',
      Color(0xFF16A34A),
      [
        (Icons.table_chart_rounded, 'Excel', Routes.excellScreen),
        (Icons.attach_file_rounded, 'Chọn tệp', Routes.pickFile),
        (Icons.folder_open_rounded, 'Thư mục hệ thống', Routes.pathProviderScreen),
        (Icons.open_in_new_rounded, 'Mở tệp', Routes.openFileScreen),
        (Icons.storage_rounded, 'Hive', Routes.infoScreen),
      ]
    ),
    (
      'Hiệu ứng',
      Color(0xFF9333EA),
      [
        (Icons.flight_takeoff_rounded, 'Hero', Routes.heroAnimationScreen),
        (Icons.grid_4x4_rounded, 'Matrix', Routes.matixScreen),
        (Icons.auto_awesome_rounded, 'Hạt', Routes.particleEngineDemo),
        (Icons.brush_rounded, 'Custom Paint', Routes.customPaintScreen),
        (Icons.animation_rounded, 'Animation', Routes.animationScreen),
      ]
    ),
    (
      'Giải trí',
      Color(0xFFDB2777),
      [
        (Icons.extension_rounded, 'Ghép tranh', Routes.tilePuzzleScreen),
        (Icons.local_movies_rounded, 'Đặt vé phim', Routes.cinemaBookingScreen),
        (Icons.tag_rounded, 'Tic Tac Toe', Routes.ticTacToeGame),
        (Icons.newspaper_rounded, 'Tin tức', Routes.newsScreen),
      ]
    ),
  ];

  @override
  Widget build(BuildContext context) {
    VoidCallback open(String route) => () => Navigator.of(context).pushNamed(route);
    return SliverAppMenu(
      balance: const BalanceInfo(balance: 12450000, funds: 8000000),
      notificationCount: 3,
      onNotificationTap: open(Routes.notificationScrollScreen),
      actions: [
        SliverMenuAction(
          icon: Icons.qr_code_scanner_rounded,
          label: 'Quét QR',
          onTap: open(Routes.qrScreen),
        ),
        SliverMenuAction(
          icon: Icons.map_rounded,
          label: 'Bản đồ',
          onTap: open(Routes.googleMapBase),
        ),
        SliverMenuAction(
          icon: Icons.chat_rounded,
          label: 'Trò chuyện',
          onTap: open(Routes.chatScreen),
        ),
        SliverMenuAction(
          icon: Icons.settings_rounded,
          label: 'Cài đặt',
          onTap: open(Routes.setting),
        ),
      ],
      groups: [
        for (final (title, color, items) in _groups)
          SliverMenuGroup(
            title: title,
            color: color,
            items: [
              for (final (icon, name, route) in items)
                SliverMenuItem(icon: icon, title: name, onTap: open(route)),
            ],
          ),
      ],
    );
  }
}
