import 'package:flutter/material.dart';

/// Moves the content against the finger, both while dragging and after letting go.
class ReversedScrollPhysics extends ScrollPhysics {
  const ReversedScrollPhysics({super.parent});

  @override
  ReversedScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      ReversedScrollPhysics(parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      super.applyPhysicsToUserOffset(position, -offset);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) =>
      super.createBallisticSimulation(position, -velocity);
}
