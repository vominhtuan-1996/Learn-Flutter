import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Offset of the item nearest to where a fling from here would have ended.
double snapTarget(ScrollMetrics position, double velocity, double itemExtent) {
  // The distance iOS friction would carry it.
  final natural =
      velocity == 0 ? position.pixels : FrictionSimulation(0.135, position.pixels, velocity).finalX;
  return ((natural / itemExtent).roundToDouble() * itemExtent)
      .clamp(position.minScrollExtent, position.maxScrollExtent);
}

/// Always comes to rest on a multiple of [itemDimension], also after a hard fling.
class SnappingScrollPhysics extends ScrollPhysics {
  const SnappingScrollPhysics({required this.itemDimension, super.parent})
      : assert(itemDimension > 0);

  static final _glide = SpringDescription.withDampingRatio(mass: 1, stiffness: 60, ratio: 1.1);

  final double itemDimension;

  @override
  SnappingScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      SnappingScrollPhysics(itemDimension: itemDimension, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (position.outOfRange) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    final target = snapTarget(position, velocity, itemDimension);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(_glide, position.pixels, target, velocity, tolerance: tolerance);
  }

  @override
  bool get allowImplicitScrolling => false;
}
