import 'dart:ui';

import 'package:flutter/material.dart';

enum NotifBannerStyle {
  filled('Đậm'),
  tonal('Nhạt'),
  outlined('Viền'),
  glass('Kính mờ');

  const NotifBannerStyle(this.label);

  final String label;
}

/// Banner **trong app**, không qua hệ điều hành nên không cần quyền thông báo.
///
/// Giữ tay trên banner để dừng đếm giờ, vuốt để đóng.
///
/// ```dart
/// LocalNotificationOverlay.show(
///   context,
///   title: 'Đã lưu',
///   body: 'Dữ liệu của bạn đã được đồng bộ.',
///   icon: Icons.cloud_done,
///   color: Colors.green,
///   style: NotifBannerStyle.glass,
///   actionLabel: 'Hoàn tác',
///   onAction: undo,
/// );
/// ```
class LocalNotificationOverlay {
  LocalNotificationOverlay._();

  static OverlayEntry? _entry;
  static GlobalKey<_BannerState>? _key;

  /// Thay banner đang hiện (nếu có). [duration] bằng [Duration.zero] thì banner ở lại đến khi
  /// người dùng đóng hoặc gọi [dismiss].
  static void show(
    BuildContext context, {
    required String title,
    String? body,
    IconData icon = Icons.notifications,
    Color color = const Color(0xFF2563EB),
    NotifBannerStyle style = NotifBannerStyle.filled,
    bool atBottom = false,
    String? imageUrl,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onTap,
  }) {
    _remove(_entry);
    final key = GlobalKey<_BannerState>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Banner(
        key: key,
        atBottom: atBottom,
        duration: duration,
        onGone: () => _remove(entry),
        builder: (countdown) => NotificationCard(
          title: title,
          body: body,
          icon: icon,
          color: color,
          style: style,
          imageUrl: imageUrl,
          actionLabel: actionLabel,
          countdown: countdown,
          onTap: () {
            onTap?.call();
            dismiss();
          },
          onAction: () {
            onAction?.call();
            dismiss();
          },
          onClose: dismiss,
        ),
      ),
    );
    _entry = entry;
    _key = key;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  /// Đóng banner hiện tại (nếu có), có hiệu ứng trượt ra.
  static void dismiss() {
    final banner = _key?.currentState;
    banner == null ? _remove(_entry) : banner.hide();
  }

  static void _remove(OverlayEntry? entry) {
    if (entry == null || entry != _entry) return;
    _entry = null;
    _key = null;
    entry.remove();
  }
}

/// Moves a card in and out and counts down until it leaves by itself.
class _Banner extends StatefulWidget {
  const _Banner({
    super.key,
    required this.builder,
    required this.atBottom,
    required this.duration,
    required this.onGone,
  });

  final Widget Function(Animation<double>? countdown) builder;
  final bool atBottom;
  final Duration duration;
  final VoidCallback onGone;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> with TickerProviderStateMixin {
  late final AnimationController _entrance;
  AnimationController? _countdown;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))
      ..forward();
    if (widget.duration > Duration.zero) {
      _countdown = AnimationController(vsync: this, duration: widget.duration, value: 1)
        ..addStatusListener((status) {
          if (status.isDismissed) hide();
        })
        ..reverse();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _countdown?.dispose();
    super.dispose();
  }

  Future<void> hide() async {
    _countdown?.stop();
    await _entrance.reverse().orCancel.catchError((_) {});
    if (mounted) widget.onGone();
  }

  @override
  Widget build(BuildContext context) {
    final slide = Tween(begin: Offset(0, widget.atBottom ? 1.4 : -1.4), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic));
    return Align(
      alignment: widget.atBottom ? Alignment.bottomCenter : Alignment.topCenter,
      child: SafeArea(
        minimum: const EdgeInsets.all(12),
        child: SlideTransition(
          position: slide,
          child: FadeTransition(
            opacity: _entrance,
            child: Dismissible(
              key: const ValueKey('banner'),
              direction: widget.atBottom ? DismissDirection.down : DismissDirection.up,
              onDismissed: (_) => widget.onGone(),
              child: Listener(
                onPointerDown: (_) => _countdown?.stop(),
                onPointerUp: (_) => _countdown?.reverse(),
                onPointerCancel: (_) => _countdown?.reverse(),
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: widget.builder(_countdown),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The look of a banner, without its movement. Also fit for a list or a preview.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    this.body,
    this.style = NotifBannerStyle.filled,
    this.imageUrl,
    this.actionLabel,
    this.countdown,
    this.onTap,
    this.onAction,
    this.onClose,
  });

  final String title;
  final String? body;
  final IconData icon;
  final Color color;
  final NotifBannerStyle style;
  final String? imageUrl;
  final String? actionLabel;

  /// From 1 to 0, drawn as a bar that runs out.
  final Animation<double>? countdown;
  final VoidCallback? onTap;
  final VoidCallback? onAction;
  final VoidCallback? onClose;

  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isFilled = style == NotifBannerStyle.filled;
    final isDark = scheme.brightness == Brightness.dark;
    // On a dark surface the accent itself would be hard to read.
    final accent = isDark ? Color.lerp(color, Colors.white, 0.45)! : color;
    final onSurface = isFilled ? Colors.white : scheme.onSurface;
    final background = switch (style) {
      NotifBannerStyle.filled => color,
      NotifBannerStyle.tonal => Color.lerp(scheme.surface, color, 0.14)!,
      NotifBannerStyle.outlined => scheme.surface,
      NotifBannerStyle.glass => scheme.surface.withValues(alpha: 0.72),
    };
    final (body, imageUrl, actionLabel, countdown) =
        (this.body, this.imageUrl, this.actionLabel, this.countdown);

    final card = Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: _radius,
        side: switch (style) {
          NotifBannerStyle.outlined => BorderSide(color: accent, width: 1.5),
          NotifBannerStyle.glass => BorderSide(color: onSurface.withValues(alpha: 0.15)),
          _ => BorderSide.none,
        },
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (imageUrl != null)
              Image.network(
                imageUrl,
                height: 120,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: isFilled ? Colors.white.withValues(alpha: 0.22) : color,
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: onSurface, fontWeight: FontWeight.w700),
                        ),
                        if (body != null && body.isNotEmpty)
                          Text(
                            body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: onSurface, fontSize: 13),
                          ),
                        if (actionLabel != null && actionLabel.isNotEmpty)
                          TextButton(
                            onPressed: onAction,
                            style: TextButton.styleFrom(
                              foregroundColor: isFilled ? Colors.white : accent,
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerLeft,
                              // Built on the theme's style, or the text loses the font of the app.
                              textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                  ),
                            ),
                            child: Text(actionLabel),
                          ),
                      ],
                    ),
                  ),
                  if (onClose != null)
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: onClose,
                      color: onSurface,
                      icon: const Icon(Icons.close, size: 18),
                    ),
                ],
              ),
            ),
            if (countdown != null)
              AnimatedBuilder(
                animation: countdown,
                builder: (_, __) => ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: countdown.value,
                    minHeight: 3,
                    color: isFilled ? Colors.white : accent,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: style == NotifBannerStyle.glass
          ? ClipRRect(
              borderRadius: _radius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: card,
              ),
            )
          : card,
    );
  }
}
