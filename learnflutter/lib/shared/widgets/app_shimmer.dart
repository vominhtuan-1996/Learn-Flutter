import 'package:flutter/material.dart';

/// Skeleton shimmer.
///
/// - Every instance reads its phase from one shared clock, so a list of 20
///   skeletons sweeps **in sync** instead of each blinking on its own beat.
/// - [AppShimmer.custom] masks the gradient over the child's own shapes.
/// - Respects Reduce Motion (static placeholder).
class AppShimmer extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius borderRadius;
  final Widget? child;

  const AppShimmer._({
    required this.width,
    required this.height,
    required this.borderRadius,
    this.child,
  });

  factory AppShimmer.box({
    required double width,
    required double height,
    double radius = 8,
  }) =>
      AppShimmer._(
        width: width,
        height: height,
        borderRadius: BorderRadius.circular(radius),
      );

  factory AppShimmer.text({
    required double width,
    double height = 14,
  }) =>
      AppShimmer._(
        width: width,
        height: height,
        borderRadius: BorderRadius.circular(4),
      );

  factory AppShimmer.circle({
    required double size,
  }) =>
      AppShimmer._(
        width: size,
        height: size,
        borderRadius: BorderRadius.circular(size / 2),
      );

  /// Shimmer over arbitrary shapes: paint them in any opaque colour (e.g. white
  /// containers); the shimmer gradient replaces their colour.
  factory AppShimmer.custom({
    required Widget child,
    double width = double.infinity,
    double height = double.infinity,
  }) =>
      AppShimmer._(
        width: width,
        height: height,
        borderRadius: BorderRadius.zero,
        child: child,
      );

  static const period = Duration(milliseconds: 1400);

  /// Shared phase 0..1 derived from wall-clock time.
  static double phase() =>
      (DateTime.now().millisecondsSinceEpoch % period.inMilliseconds) /
      period.inMilliseconds;

  static (Color, Color) colorsOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? (const Color(0xFF2A2A2A), const Color(0xFF3A3A3A))
          : (const Color(0xFFE0E0E0), const Color(0xFFF5F5F5));

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  // Only drives repaints; the actual phase comes from AppShimmer.phase().
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: AppShimmer.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _ticker.stop();
    } else if (!_ticker.isAnimating) {
      _ticker.repeat();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  LinearGradient _gradient(Color base, Color highlight, double t) {
    final x = -1.5 + 3 * t; // band travels from left to right
    return LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [base, highlight, base],
      stops: [
        (x - 0.35).clamp(0.0, 1.0),
        x.clamp(0.0, 1.0),
        (x + 0.35).clamp(0.0, 1.0),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final (base, highlight) = AppShimmer.colorsOf(context);
    final still = MediaQuery.of(context).disableAnimations;

    return AnimatedBuilder(
      animation: _ticker,
      builder: (_, child) {
        final g = still
            ? LinearGradient(colors: [base, base])
            : _gradient(base, highlight, AppShimmer.phase());
        if (widget.child != null) {
          return SizedBox(
            width: widget.width,
            height: widget.height,
            child: ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: g.createShader,
              child: child,
            ),
          );
        }
        return ClipRRect(
          borderRadius: widget.borderRadius,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: DecoratedBox(decoration: BoxDecoration(gradient: g)),
          ),
        );
      },
      child: widget.child,
    );
  }
}
