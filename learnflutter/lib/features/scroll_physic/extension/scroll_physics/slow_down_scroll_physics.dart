import 'package:flutter/material.dart';

/// Divides the speed by [factor], both while dragging and after letting go.
class SlowDownScrollPhysics extends ScrollPhysics {
  const SlowDownScrollPhysics({this.factor = 3, super.parent}) : assert(factor > 0);

  final double factor;

  @override
  SlowDownScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      SlowDownScrollPhysics(factor: factor, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      super.applyPhysicsToUserOffset(position, offset / factor);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) =>
      super.createBallisticSimulation(position, velocity / factor);
}
