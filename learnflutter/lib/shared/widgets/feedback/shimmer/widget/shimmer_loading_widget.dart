import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/shimmer_widget.dart';

/// Paints the light of the [Shimmer] above over everything that [child] paints.
///
/// Without a [Shimmer] above, it just shows [child].
class ShimmerLoading extends StatelessWidget {
  const ShimmerLoading({
    super.key,
    required this.isLoading,
    required this.child,
  });

  final bool isLoading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shimmer = isLoading ? Shimmer.of(context) : null;
    if (shimmer == null) return child;
    return AnimatedBuilder(
      animation: shimmer.shimmerChanges,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (_) => shimmer.shaderFor(context.findRenderObject()! as RenderBox),
        child: child,
      ),
      child: child,
    );
  }
}
