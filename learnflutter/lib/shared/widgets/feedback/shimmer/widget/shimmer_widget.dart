import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/shimmer_utils/shimmer_utils.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/shimmer_loading_widget.dart';

/// Runs one band of light over its whole area. Every [ShimmerLoading] below shows its part.
class Shimmer extends StatefulWidget {
  static ShimmerState? of(BuildContext context) {
    return context.findAncestorStateOfType<ShimmerState>();
  }

  const Shimmer({
    super.key,
    this.linearGradient,
    this.child,
  });

  /// By default [ShimmerUtils.gradientOf] the current theme.
  final LinearGradient? linearGradient;
  final Widget? child;

  @override
  ShimmerState createState() => ShimmerState();
}

class ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController.unbounded(vsync: this, value: -0.5);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmerController.value = -0.5; // The band is outside: plain placeholders.
    } else if (!_shimmerController.isAnimating) {
      _shimmerController.repeat(
        min: -0.5,
        max: 1.5,
        period: const Duration(milliseconds: 1400),
      );
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  Listenable get shimmerChanges => _shimmerController;

  /// The light as seen from [descendant]. Only valid while painting, when all sizes are known.
  Shader shaderFor(RenderBox descendant) {
    final area = context.findRenderObject()! as RenderBox;
    final gradient = widget.linearGradient ?? ShimmerUtils.gradientOf(context);
    final origin = descendant.localToGlobal(Offset.zero, ancestor: area);
    return LinearGradient(
      colors: gradient.colors,
      stops: gradient.stops,
      begin: gradient.begin,
      end: gradient.end,
      tileMode: gradient.tileMode,
      transform: SlidingGradientTransform(slidePercent: _shimmerController.value),
    ).createShader(-origin & area.size);
  }

  @override
  Widget build(BuildContext context) {
    return widget.child ?? const SizedBox();
  }
}
