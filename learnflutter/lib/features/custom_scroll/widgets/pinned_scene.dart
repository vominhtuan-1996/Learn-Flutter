import 'package:flutter/material.dart';

/// Draws a scene of the given size at [progress], from 0 to 1.
typedef SceneBuilder = Widget Function(Size size, double progress);

/// A sliver that fills the screen and stays there while the user scrolls through [screens]
/// more screens, which play the scene forwards and backwards. Then it scrolls away.
class PinnedScene extends StatelessWidget {
  const PinnedScene({super.key, required this.builder, this.screens = 4}) : assert(screens > 0);

  final SceneBuilder builder;
  final double screens;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (_, constraints) => SliverPersistentHeader(
          delegate: _SceneDelegate(
            size: Size(constraints.crossAxisExtent, constraints.viewportMainAxisExtent),
            screens: screens,
            builder: builder,
          ),
        ),
      );
}

/// A header that is not pinned keeps its top in place until it has shrunk from [maxExtent] to
/// [minExtent]. With a minimum of one whole screen, that is exactly a pinned scene.
class _SceneDelegate extends SliverPersistentHeaderDelegate {
  const _SceneDelegate({required this.size, required this.screens, required this.builder});

  final Size size;
  final double screens;
  final SceneBuilder builder;

  @override
  double get minExtent => size.height;

  @override
  double get maxExtent => size.height * (1 + screens);

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Align(
        alignment: Alignment.topCenter,
        child: SizedBox.fromSize(
          size: size,
          child: ClipRect(
            child: builder(size, (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0)),
          ),
        ),
      );

  @override
  bool shouldRebuild(_SceneDelegate old) =>
      old.size != size || old.screens != screens || old.builder != builder;
}
