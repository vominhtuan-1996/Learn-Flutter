import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'local_notification_service.dart';

/// Các loại thông báo có giao diện riêng. Từ [progress] trở đi cần dữ liệu, dùng các hàm showXxx.
enum NotifType {
  info('NOTIF_INFO', 'Thông tin', Icons.info, Color(0xFF4F46E5), 'Xem'),
  success('NOTIF_SUCCESS', 'Thành công', Icons.check_circle, Color(0xFF15803D), 'Đã rõ'),
  warning('NOTIF_WARNING', 'Cảnh báo', Icons.warning, Color(0xFFC2410C), 'Xử lý'),
  promo('NOTIF_PROMO', 'Khuyến mãi', Icons.sell, Color(0xFF7E22CE), 'Nhận ưu đãi'),
  image('NOTIF_IMAGE', 'Hình ảnh', Icons.image, Color(0xFF0369A1), 'Xem ảnh'),
  progress('NOTIF_PROGRESS', 'Tiến độ', Icons.local_shipping, Color(0xFF15803D), 'Xem chi tiết'),
  countdown('NOTIF_COUNTDOWN', 'Đếm ngược', Icons.timer, Color(0xFFC2410C), 'Mua ngay'),
  carousel('NOTIF_CAROUSEL', 'Nhiều ảnh', Icons.view_carousel, Color(0xFF4F46E5), 'Xem ngay'),
  rating('NOTIF_RATING', 'Đánh giá', Icons.star, Color(0xFFB45309), 'Mở app'),
  chat('NOTIF_CHAT', 'Tin nhắn', Icons.chat, Color(0xFF4F46E5), 'Mở chat'),
  chart('NOTIF_CHART', 'Biểu đồ', Icons.show_chart, Color(0xFF15803D), 'Xem chi tiết'),
  poll('NOTIF_POLL', 'Bình chọn', Icons.poll, Color(0xFF7E22CE), 'Mở app');

  const NotifType(this.categoryId, this.label, this.icon, this.color, this.action);

  /// Cho iOS biết dùng view nào của NotificationContent.
  final String categoryId;
  final String label;
  final IconData icon;

  /// Đủ đậm để đặt chữ trắng lên trên.
  final Color color;
  final String action;
}

/// Người dùng tương tác ngay trên thông báo. [kind]: `rating` (value = số sao),
/// `vote` (value = vị trí lựa chọn, từ 0), `reply` (value = nội dung trả lời).
typedef NotifEvent = ({int id, String kind, String value});

/// Custom native notification:
/// - Android: RemoteViews XML via MethodChannel
/// - iOS:     flutter_local_notifications + categoryIdentifier → NotificationContent.appex
///
/// iOS: reuses LocalNotificationService.plugin (same FlutterLocalNotificationsPlugin
/// singleton) — creating a second instance would double-init the native
/// UNUserNotificationCenter delegate, resetting defaultPresent* flags and
/// silently breaking foreground notification display.
class CustomNotificationService {
  CustomNotificationService._() {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'onEvent') return;
      final args = call.arguments as Map;
      _events.add((id: args['id'] as int, kind: args['kind'] as String, value: args['value'] as String));
    });
  }
  static final instance = CustomNotificationService._();

  static const _channel = MethodChannel('com.learnflutter/custom_notification');
  int _idCounter = 9000;

  final _events = StreamController<NotifEvent>.broadcast();

  /// Kết quả từ rating, poll, chat.
  // ponytail: không lưu lại; app đã tắt hẳn hoặc chưa listen thì sự kiện có thể mất.
  // Cần chắc chắn thì lưu ở native rồi đọc khi mở app.
  Stream<NotifEvent> get events => _events.stream;

  // Shared plugin — NOT a new instance.
  FlutterLocalNotificationsPlugin get _plugin => LocalNotificationService.instance.plugin;

  /// Các bước, vd theo dõi đơn hàng. [current] tính từ 0.
  /// Gọi lại với cùng [id] để cập nhật thông báo đang hiện.
  Future<int?> showProgress({
    required String title, required String body,
    required List<String> steps, required int current, int? id, String payload = '',
  }) => show(
        id: id, title: title, body: body, payload: payload, type: NotifType.progress,
        data: {'steps': steps, 'current': current},
      );

  /// Đếm ngược tới [endsAt]. Android tự gỡ thông báo khi hết giờ (API 26+).
  Future<int?> showCountdown({
    required String title, required String body, required DateTime endsAt,
    int? id, String payload = '',
  }) => show(
        id: id, title: title, body: body, payload: payload, type: NotifType.countdown,
        data: {'endsAt': endsAt.millisecondsSinceEpoch},
      );

  /// Nhiều ảnh: iOS vuốt ngang, Android tự chuyển (tối đa 5 ảnh).
  Future<int?> showCarousel({
    required String title, required String body, required List<String> imageUrls,
    int? id, String payload = '',
  }) => show(
        id: id, title: title, body: body, payload: payload, type: NotifType.carousel,
        data: {'imageUrls': imageUrls},
      );

  /// Chấm 1–5 sao ngay trên thông báo, kết quả ở [events].
  Future<int?> showRating({
    required String title, required String body, int? id, String payload = '',
  }) => show(id: id, title: title, body: body, payload: payload, type: NotifType.rating, data: const {});

  /// Hội thoại, trả lời ngay trên thông báo. sender = null là tin của người dùng.
  Future<int?> showChat({
    required String title, required List<({String? sender, String text})> messages,
    int? id, String payload = '',
  }) => show(
        id: id, title: title, body: messages.isEmpty ? '' : messages.last.text,
        payload: payload, type: NotifType.chat,
        data: {'messages': [for (final m in messages) {'sender': m.sender, 'text': m.text}]},
      );

  /// Biểu đồ đường (cần từ 2 điểm). iOS rê tay để xem từng điểm.
  Future<int?> showChart({
    required String title, required String body, required List<double> points,
    String unit = '', int? id, String payload = '',
  }) => show(
        id: id, title: title, body: body, payload: payload, type: NotifType.chart,
        data: {'points': points, 'unit': unit},
      );

  /// Bình chọn, tối đa 4 lựa chọn. [votes] là số phiếu hiện có theo thứ tự [options].
  Future<int?> showPoll({
    required String title, required String body, required List<String> options,
    List<int> votes = const [], int? id, String payload = '',
  }) => show(
        id: id, title: title, body: body, payload: payload, type: NotifType.poll,
        data: {'options': options, 'votes': votes},
      );

  Future<int?> show({
    required String title,
    required String body,
    String payload = '',
    int? id,
    NotifType type = NotifType.info,
    /// Ảnh cho type = image. iOS: ghi đè payload để extension load.
    String? imageUrl,
    /// Dữ liệu cho mẫu nâng cao. iOS: payload trả về onTap là JSON của data,
    /// kèm payload gốc ở key 'payload'.
    Map<String, Object?>? data,
    /// Màu nhấn và chữ trên nút, chỉ có tác dụng trên Android (iOS theo loại).
    Color? color,
    String? action,
  }) async {
    if (kIsWeb) return null;
    final notiId = id ?? _idCounter++;

    if (Platform.isIOS) {
      final iosPayload = data != null
          ? jsonEncode({...data, 'payload': payload})
          : (type == NotifType.image && imageUrl != null) ? imageUrl : payload;
      return _showIOS(id: notiId, title: title, body: body, payload: iosPayload, type: type);
    }
    if (Platform.isAndroid) {
      return _showAndroid(
        id: notiId, title: title, body: body, payload: payload, type: type, imageUrl: imageUrl, data: data,
        color: color, action: action,
      );
    }
    return null;
  }

  Future<int?> _showAndroid({
    required int id, required String title, required String body, required String payload,
    required NotifType type, String? imageUrl, Map<String, Object?>? data,
    Color? color, String? action,
  }) async {
    try {
      await _channel.invokeMethod('showCustomNotification', {
        'id': id, 'title': title, 'body': body, 'payload': payload,
        'type': type.name, 'imageUrl': imageUrl, 'data': data,
        'color': color?.toARGB32(), 'action': action,
      });
      return id;
    } catch (e) {
      debugPrint('[CustomNotif] Android error: $e');
      return null;
    }
  }

  Future<int?> _showIOS({
    required int id, required String title, required String body,
    required String payload, required NotifType type,
  }) async {
    try {
      await _plugin.show(
        id, title, body,
        NotificationDetails(
          iOS: DarwinNotificationDetails(
            categoryIdentifier: type.categoryId,
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            presentBanner: true,
            presentList: true,
            interruptionLevel: InterruptionLevel.active,
          ),
        ),
        payload: payload,
      );
      return id;
    } catch (e) {
      debugPrint('[CustomNotif] iOS error: $e');
      return null;
    }
  }
}
