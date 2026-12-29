import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:learnflutter/core/services/local_notification/custom_notification_service.dart';
import 'package:learnflutter/core/services/local_notification/local_notification_widget.dart';

/// Puts a notification together, shows what it will look like, and sends it.
class NotificationCustomizer extends StatefulWidget {
  const NotificationCustomizer({
    super.key,
    required this.title,
    required this.body,
    required this.onLog,
    required this.onSent,
  });

  /// The texts, typed elsewhere on the page.
  final TextEditingController title;
  final TextEditingController body;
  final ValueChanged<String> onLog;

  /// Gets the id of a notification that went to the system.
  final ValueChanged<int> onSent;

  static const colors = [
    Color(0xFF0F766E),
    Color(0xFFBE123C),
    Color(0xFFA16207),
    Color(0xFF1F2937),
  ];

  /// The kinds that need nothing more than a title and a body.
  static const types = [
    NotifType.info,
    NotifType.success,
    NotifType.warning,
    NotifType.promo,
    NotifType.image,
  ];

  @override
  State<NotificationCustomizer> createState() => _NotificationCustomizerState();
}

class _NotificationCustomizerState extends State<NotificationCustomizer> {
  static const _imageUrl = 'https://picsum.photos/seed/notif/800/400';

  final _action = TextEditingController();
  var _type = NotifType.info;
  var _style = NotifBannerStyle.filled;
  Color? _color;
  var _atBottom = false;
  var _seconds = 4;

  @override
  void dispose() {
    _action.dispose();
    super.dispose();
  }

  String get _title {
    final text = widget.title.text.trim();
    return text.isEmpty ? _type.label : text;
  }

  String get _body => widget.body.text.trim();
  String get _actionLabel => _action.text.trim().isEmpty ? _type.action : _action.text.trim();
  String? get _image => _type == NotifType.image ? _imageUrl : null;

  Future<void> _send() async {
    final id = await CustomNotificationService.instance.show(
      title: _title,
      body: _body,
      type: _type,
      payload: 'custom_${_type.name}',
      color: _color,
      action: _actionLabel,
      imageUrl: _image,
    );
    if (!mounted) return;
    if (id != null) widget.onSent(id);
    widget.onLog(id == null ? '❌ Không gửi được ${_type.label}' : '✅ Đã gửi ${_type.label} id=$id');
  }

  void _showInApp() => LocalNotificationOverlay.show(
        context,
        title: _title,
        body: _body,
        icon: _type.icon,
        color: _color ?? _type.color,
        style: _style,
        atBottom: _atBottom,
        imageUrl: _image,
        actionLabel: _actionLabel,
        duration: Duration(seconds: _seconds),
        onTap: () => widget.onLog('Bấm vào banner'),
        onAction: () => widget.onLog('Bấm nút $_actionLabel'),
      );

  @override
  Widget build(BuildContext context) {
    final isIOS = !kIsWeb && Platform.isIOS;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([widget.title, widget.body, _action]),
              builder: (_, __) => NotificationCard(
                title: _title,
                body: _body,
                icon: _type.icon,
                color: _color ?? _type.color,
                style: _style,
                imageUrl: _image,
                actionLabel: _actionLabel,
                onAction: () {}, // Without it the button looks switched off.
              ),
            ),
            const _Label('Loại'),
            _chips(NotificationCustomizer.types, _type, (type) => type.label, (type) => _type = type),
            const _Label('Màu nhấn'),
            Wrap(
              spacing: 8,
              children: [
                for (final (i, color) in [null, ...NotificationCustomizer.colors].indexed)
                  IconButton(
                    tooltip: color == null ? 'Màu theo loại' : 'Màu $i',
                    isSelected: _color == color,
                    onPressed: () => setState(() => _color = color),
                    style: IconButton.styleFrom(
                      backgroundColor: color ?? _type.color,
                      foregroundColor: Colors.white,
                    ),
                    selectedIcon: const Icon(Icons.check),
                    icon: Icon(color == null ? Icons.auto_awesome : null),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _action,
              maxLength: 20,
              decoration: InputDecoration(
                labelText: 'Chữ trên nút',
                hintText: _type.action,
                border: const OutlineInputBorder(),
                isDense: true,
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _send,
              icon: const Icon(Icons.notifications_active),
              label: const Text('Gửi ra hệ thống'),
            ),
            if (isIOS)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Trên iOS, nhấn giữ thông báo để thấy giao diện riêng. '
                  'Màu và chữ trên nút theo loại thông báo.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            const Divider(height: 28),
            const _Label('Kiểu banner trong app'),
            _chips(NotifBannerStyle.values, _style, (style) => style.label, (s) => _style = s),
            const _Label('Vị trí'),
            _chips([false, true], _atBottom, (v) => v ? 'Dưới' : 'Trên', (v) => _atBottom = v),
            const _Label('Tự đóng'),
            _chips(
                [2, 4, 8, 0], _seconds, (s) => s == 0 ? 'Không' : '$s giây', (s) => _seconds = s),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _showInApp,
              icon: const Icon(Icons.web_asset),
              label: const Text('Hiện trong app'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chips<T>(List<T> values, T selected, String Function(T) label, void Function(T) onPick) =>
      Wrap(
        spacing: 6,
        children: [
          for (final value in values)
            ChoiceChip(
              label: Text(label(value)),
              selected: value == selected,
              onSelected: (_) => setState(() => onPick(value)),
            ),
        ],
      );
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge),
      );
}
