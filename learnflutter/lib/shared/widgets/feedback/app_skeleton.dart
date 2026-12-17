import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/feedback/app_shimmer.dart';

/// Skeleton loading có sẵn mẫu. Cả khối dùng **một** shimmer (ShaderMask) nên dải sáng
/// quét liền mạch qua mọi dòng thay vì mỗi ô nháy riêng.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton._(this._child);

  final Widget _child;

  /// List row: avatar + [lines] text bars.
  factory AppSkeleton.listTile({bool avatar = true, int lines = 2}) =>
      AppSkeleton._(_Tile(avatar: avatar, lines: lines));

  /// Card: image block + title + subtitle.
  factory AppSkeleton.card({double imageHeight = 140}) =>
      AppSkeleton._(_Card(imageHeight: imageHeight));

  /// [count] list rows under one shimmer.
  factory AppSkeleton.list(
          {int count = 6, bool avatar = true, int lines = 2}) =>
      AppSkeleton._(Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: _Tile(avatar: avatar, lines: lines, seed: i),
            ),
        ],
      ));

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Đang tải',
      excludeSemantics: true,
      child: AppShimmer.custom(height: double.infinity, child: _child),
    );
  }
}

/// Opaque placeholder shape — ShaderMask replaces its colour with the shimmer.
class _Bone extends StatelessWidget {
  const _Bone(
      {this.width, required this.height, this.radius = 6, this.circle = false});

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(radius),
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.avatar, required this.lines, this.seed = 0});

  final bool avatar;
  final int lines;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (avatar) ...[
          const _Bone(width: 44, height: 44, circle: true),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var l = 0; l < lines; l++) ...[
                if (l > 0) const SizedBox(height: 8),
                // Varying widths look less robotic.
                FractionallySizedBox(
                  widthFactor:
                      l == 0 ? 0.7 - (seed % 3) * 0.1 : 0.45 + (seed % 2) * 0.1,
                  child: _Bone(height: l == 0 ? 14 : 11),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.imageHeight});

  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _Bone(height: imageHeight, radius: 14),
        const SizedBox(height: 12),
        const FractionallySizedBox(widthFactor: 0.8, child: _Bone(height: 16)),
        const SizedBox(height: 8),
        const FractionallySizedBox(widthFactor: 0.5, child: _Bone(height: 12)),
      ],
    );
  }
}
