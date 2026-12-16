import 'dart:ui';

/// Static data — defined once when activity starts, không thay đổi.
/// Style fields (icon, colors, etaLabel) customize Lock Screen banner + Dynamic Island.
class LiveActivityData {
  const LiveActivityData({
    required this.title,
    required this.subtitle,
    this.icon = 'bicycle.circle.fill',
    this.accentColor = const Color(0xFF007AFF),
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.textColor = const Color(0xFF000000),
    this.etaLabel = 'còn lại',
  });

  final String title;
  final String subtitle;

  /// SF Symbol name, e.g. `bicycle.circle.fill`, `takeoutbag.and.cup.and.straw.fill`.
  final String icon;

  /// Icon, ETA, progress bar.
  final Color accentColor;

  /// Lock Screen banner background (Dynamic Island is always black).
  final Color backgroundColor;

  /// Title/status text on Lock Screen banner.
  final Color textColor;

  /// Caption under ETA.
  final String etaLabel;

  Map<String, dynamic> toMap() => {
        'title': title,
        'subtitle': subtitle,
        'icon': icon,
        'accentColor': accentColor.toARGB32(),
        'backgroundColor': backgroundColor.toARGB32(),
        'textColor': textColor.toARGB32(),
        'etaLabel': etaLabel,
      };
}

/// Dynamic data — cập nhật qua [LiveActivityService.update].
class LiveActivityState {
  const LiveActivityState({
    required this.status,
    required this.eta,
    required this.progress,
  });

  final String status;
  final String eta;

  /// 0.0 → 1.0
  final double progress;

  Map<String, dynamic> toMap() => {
        'status': status,
        'eta': eta,
        'progress': progress,
      };
}
