import 'package:flutter/material.dart';
import 'package:learnflutter/core/utils/vn_format.dart';
import 'package:learnflutter/shared/widgets/gestures/tap.dart';

/// Avatar: ảnh mạng (có placeholder khi tải / lỗi) hoặc chữ cái đầu trên nền gradient
/// **màu cố định theo tên** (cùng một người luôn cùng màu).
class AppAvatar extends StatelessWidget {
  final String? imageUrl;
  final String? name;
  final double size;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;

  /// Override the name-derived gradient.
  final List<Color>? colors;

  const AppAvatar({
    super.key,
    this.imageUrl,
    this.name,
    this.size = 40,
    this.borderColor,
    this.borderWidth = 0,
    this.onTap,
    this.colors,
  });

  static const palette = [
    [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    [Color(0xFF0EA5E9), Color(0xFF2563EB)],
    [Color(0xFF10B981), Color(0xFF059669)],
    [Color(0xFFF59E0B), Color(0xFFEA580C)],
    [Color(0xFFEC4899), Color(0xFFDB2777)],
    [Color(0xFF14B8A6), Color(0xFF0D9488)],
  ];

  /// Stable across runs (String.hashCode is not guaranteed stable between isolates).
  static List<Color> colorsFor(String? name) {
    final n = name?.trim() ?? '';
    var h = 0;
    for (final c in n.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return palette[h % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final gradient = colors ?? colorsFor(name);
    final avatar = Semantics(
      label: name,
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: borderWidth > 0
              ? Border.all(
                  color: borderColor ?? gradient.last,
                  width: borderWidth,
                )
              : null,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
        ),
        child: ClipOval(child: _content()),
      ),
    );

    if (onTap == null) return avatar;
    return Tap(onTap: onTap, child: avatar);
  }

  Widget _content() {
    final initials = _initials();
    if (imageUrl == null || imageUrl!.isEmpty) return initials;
    return Image.network(
      imageUrl!,
      width: size,
      height: size,
      fit: BoxFit.cover,
      // Initials show while loading and if the image fails.
      loadingBuilder: (_, child, progress) => progress == null ? child : initials,
      errorBuilder: (_, __, ___) => initials,
    );
  }

  Widget _initials() => Center(
        child: Text(
          initialsOf(name ?? ''),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.36,
          ),
        ),
      );
}
