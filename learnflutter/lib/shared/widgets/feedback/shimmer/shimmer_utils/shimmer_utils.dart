import 'package:flutter/material.dart';

class ShimmerUtils {
  /// Colors of placeholders at rest and where the light hits them.
  static (Color base, Color highlight) colorsOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? (const Color(0xFF2A2D34), const Color(0xFF4A4F5A))
          : (const Color(0xFFE2E5EA), const Color(0xFFF8FAFC));

  /// A soft band of light, in the colors of the current theme.
  static LinearGradient gradientOf(BuildContext context) {
    final (base, highlight) = colorsOf(context);
    return LinearGradient(
      colors: [base, highlight, base],
      stops: const [0.1, 0.25, 0.4],
      begin: const Alignment(-1, -0.3),
      end: const Alignment(1, 0.3),
    );
  }
}

/// Moves a gradient sideways by [slidePercent] of its width.
class SlidingGradientTransform extends GradientTransform {
  const SlidingGradientTransform({
    required this.slidePercent,
  });

  final double slidePercent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}
