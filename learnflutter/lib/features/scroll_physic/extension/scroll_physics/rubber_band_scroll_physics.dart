import 'package:flutter/widgets.dart';

/// Bounces like iOS, but gives way only [stretch] as much past the edges.
class RubberBandScrollPhysics extends BouncingScrollPhysics {
  const RubberBandScrollPhysics({super.parent, this.stretch = 0.35})
      : assert(stretch > 0 && stretch <= 1);

  /// 1 = as loose as iOS, towards 0 = stiffer.
  final double stretch;

  @override
  RubberBandScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      RubberBandScrollPhysics(parent: buildParent(ancestor), stretch: stretch);

  @override
  double frictionFactor(double overscrollFraction) =>
      super.frictionFactor(overscrollFraction) * stretch;
}
