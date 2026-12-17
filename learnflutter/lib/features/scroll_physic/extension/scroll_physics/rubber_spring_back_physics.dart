import 'package:flutter/widgets.dart';

/// Springs back past the edges with a few visible swings.
class RubberSpringBackPhysics extends BouncingScrollPhysics {
  const RubberSpringBackPhysics({super.parent});

  static const _loose = SpringDescription(mass: 0.5, stiffness: 120, damping: 5);

  @override
  RubberSpringBackPhysics applyTo(ScrollPhysics? ancestor) =>
      RubberSpringBackPhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring => _loose;

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (!position.outOfRange) return super.createBallisticSimulation(position, velocity);
    final edge = position.pixels < position.minScrollExtent
        ? position.minScrollExtent
        : position.maxScrollExtent;
    return ScrollSpringSimulation(
      _loose,
      position.pixels,
      edge,
      velocity,
      tolerance: toleranceFor(position),
    );
  }
}
