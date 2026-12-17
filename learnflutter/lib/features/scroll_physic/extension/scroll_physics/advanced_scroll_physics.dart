import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/snapping_scroll_physics.dart';

/// Moves exactly one item per swipe, however hard it is.
class OneItemScrollPhysics extends ScrollPhysics {
  const OneItemScrollPhysics({required this.itemExtent, super.parent});

  static final _quick = SpringDescription.withDampingRatio(mass: 0.5, stiffness: 110, ratio: 1.05);

  final double itemExtent;

  @override
  OneItemScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      OneItemScrollPhysics(itemExtent: itemExtent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (position.outOfRange) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    var item = position.pixels / itemExtent;
    if (velocity.abs() > tolerance.velocity) item += velocity.sign * 0.5;
    final target = (item.roundToDouble() * itemExtent)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(_quick, position.pixels, target, velocity, tolerance: tolerance);
  }
}

/// Glides almost without friction and bounces off both ends of the list.
class PinballScrollPhysics extends ScrollPhysics {
  const PinballScrollPhysics({super.parent});

  @override
  PinballScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      PinballScrollPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final tolerance = toleranceFor(position);
    if (position.outOfRange ||
        position.maxScrollExtent <= position.minScrollExtent ||
        velocity.abs() < tolerance.velocity) {
      return super.createBallisticSimulation(position, velocity);
    }
    return PinballSimulation(
      position: position.pixels,
      velocity: velocity,
      min: position.minScrollExtent,
      max: position.maxScrollExtent,
      tolerance: tolerance,
    );
  }
}

/// Friction along an endless line, folded back and forth between [min] and [max].
class PinballSimulation extends Simulation {
  PinballSimulation({
    required double position,
    required double velocity,
    required this.min,
    required this.max,
    super.tolerance,
  })  : assert(max > min),
        _glide = FrictionSimulation(0.4, position - min, velocity, tolerance: tolerance);

  final double min;
  final double max;
  final FrictionSimulation _glide;

  double get _range => max - min;

  /// Position within one trip there and back.
  double _lap(double time) => _glide.x(time) % (_range * 2);

  @override
  double x(double time) {
    final lap = _lap(time);
    return min + (lap <= _range ? lap : _range * 2 - lap);
  }

  @override
  double dx(double time) => _lap(time) <= _range ? _glide.dx(time) : -_glide.dx(time);

  @override
  bool isDone(double time) => _glide.isDone(time);
}

/// Thick as honey: heavy to drag and it stops soon after letting go.
class HoneyScrollPhysics extends ClampingScrollPhysics {
  const HoneyScrollPhysics({super.parent});

  @override
  HoneyScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      HoneyScrollPhysics(parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) => offset * 0.35;

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final tolerance = toleranceFor(position);
    if (position.outOfRange) return super.createBallisticSimulation(position, velocity);
    if (velocity.abs() < tolerance.velocity) return null;
    if (velocity > 0 && position.pixels >= position.maxScrollExtent) return null;
    if (velocity < 0 && position.pixels <= position.minScrollExtent) return null;
    return FrictionSimulation(0.004, position.pixels, velocity * 0.4, tolerance: tolerance);
  }
}

/// The content falls to the end of the list and bounces there. Throw it up to read the start.
class GravityScrollPhysics extends ClampingScrollPhysics {
  const GravityScrollPhysics({super.parent});

  @override
  GravityScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      GravityScrollPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (position.outOfRange) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    final isOnFloor = position.maxScrollExtent - position.pixels < tolerance.distance;
    if (isOnFloor && velocity > -GravitySimulation.restVelocity) return null;
    return GravitySimulation(
      position: position.pixels,
      velocity: velocity,
      ceiling: position.minScrollExtent,
      floor: position.maxScrollExtent,
    );
  }
}

/// A ball thrown between [ceiling] and [floor], worked out bounce by bounce up front.
class GravitySimulation extends Simulation {
  GravitySimulation({
    required double position,
    required double velocity,
    required this.ceiling,
    required this.floor,
  }) {
    var start = 0.0;
    var from = position;
    var speed = velocity;
    while (_arcs.length < _maxArcs) {
      _arcs.add((start, from, speed));
      final rise = speed * speed / (2 * _gravity);
      final hitsCeiling = speed < 0 && from - rise < ceiling;
      final end = hitsCeiling ? ceiling : floor;
      // Root of from + speed t + g t^2 / 2 = end: the first one upwards, the later one downwards.
      final root = math.sqrt(math.max(0, speed * speed + 2 * _gravity * (end - from)));
      final time = ((hitsCeiling ? -root : root) - speed) / _gravity;
      start += math.max(0, time);
      speed = -(speed + _gravity * time) * _restitution;
      from = end;
      if (!hitsCeiling && speed.abs() < restVelocity) break;
    }
    _end = start;
  }

  static const double restVelocity = 60;
  static const double _gravity = 2400;

  /// Speed kept after each bounce.
  static const double _restitution = 0.45;
  static const int _maxArcs = 40;

  final double ceiling;
  final double floor;

  /// Start time, start position and start velocity of each flight.
  final _arcs = <(double, double, double)>[];
  late final double _end;

  (double, double, double) _arcAt(double time) => _arcs.lastWhere((arc) => arc.$1 <= time);

  @override
  double x(double time) {
    if (time >= _end) return floor;
    final (start, from, speed) = _arcAt(time);
    final t = time - start;
    return (from + speed * t + _gravity * t * t / 2).clamp(ceiling, floor);
  }

  @override
  double dx(double time) {
    if (time >= _end) return 0;
    final (start, _, speed) = _arcAt(time);
    return speed + _gravity * (time - start);
  }

  @override
  bool isDone(double time) => time >= _end;
}

/// Boosts every swipe, and swiping again before it stops adds the speed that was left.
class TurboScrollPhysics extends BouncingScrollPhysics {
  const TurboScrollPhysics({super.parent});

  static const double _topSpeed = 40000;
  static const double _boost = 1.8;

  /// Flutter drops the momentum when the new swipe is slower than half of it, so carrying over
  /// more than this would make ordinary swipes lose everything.
  static const double _maxCarried = 5000;

  @override
  TurboScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      TurboScrollPhysics(parent: buildParent(ancestor));

  @override
  double get maxFlingVelocity => _topSpeed;

  @override
  double carriedMomentum(double existingVelocity) =>
      super.carriedMomentum(existingVelocity).clamp(-_maxCarried, _maxCarried);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) =>
      super.createBallisticSimulation(
        position,
        position.outOfRange ? velocity : (velocity * _boost).clamp(-_topSpeed, _topSpeed),
      );
}

/// Like a ratchet: the list only moves on, never back.
class OneWayScrollPhysics extends ClampingScrollPhysics {
  const OneWayScrollPhysics({super.parent});

  @override
  OneWayScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      OneWayScrollPhysics(parent: buildParent(ancestor));

  // A positive offset is the finger moving down, which would scroll back.
  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) => math.min(offset, 0);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) =>
      super.createBallisticSimulation(position, math.max(velocity, 0));
}

/// Tied to the start of the list by an elastic cord: peek further down, then let go.
class TetherScrollPhysics extends BouncingScrollPhysics {
  const TetherScrollPhysics({super.parent});

  static final _cord = SpringDescription.withDampingRatio(mass: 1, stiffness: 34, ratio: 0.55);

  @override
  TetherScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      TetherScrollPhysics(parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (position.outOfRange) return super.applyPhysicsToUserOffset(position, offset);
    // The further out, the harder the cord pulls.
    final stretch = (position.pixels - position.minScrollExtent) / position.viewportDimension;
    return offset > 0 ? offset : offset / (1 + stretch);
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final tolerance = toleranceFor(position);
    final isHome = (position.pixels - position.minScrollExtent).abs() < tolerance.distance;
    if (isHome && velocity.abs() < tolerance.velocity) return null;
    return ScrollSpringSimulation(
      _cord,
      position.pixels,
      position.minScrollExtent,
      velocity,
      tolerance: tolerance,
    );
  }
}

/// Every item is a small magnet: hard to pull away from, easy to cross in between.
class MagnetScrollPhysics extends SnappingScrollPhysics {
  const MagnetScrollPhysics({required super.itemDimension, super.parent});

  @override
  MagnetScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      MagnetScrollPhysics(itemDimension: itemDimension, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (position.outOfRange) return super.applyPhysicsToUserOffset(position, offset);
    final phase = position.pixels / itemDimension;
    final distance = (phase - phase.roundToDouble()).abs() * 2; // 0 on an item, 1 halfway.
    return offset * (0.25 + 1.15 * distance);
  }
}

/// Spins for a long time, slows down by itself and always stops on an item.
class RouletteScrollPhysics extends ScrollPhysics {
  const RouletteScrollPhysics({required this.itemExtent, super.parent});

  /// Share of the speed left after one second. Normal scrolling keeps 0.135.
  static const double _drag = 0.42;

  final double itemExtent;

  @override
  RouletteScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      RouletteScrollPhysics(itemExtent: itemExtent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (position.outOfRange) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    final natural = velocity.abs() < tolerance.velocity
        ? position.pixels
        : FrictionSimulation(_drag, position.pixels, velocity).finalX;
    final target = ((natural / itemExtent).roundToDouble() * itemExtent)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    final distance = target - position.pixels;
    if (distance.abs() < tolerance.distance) return null;
    if (distance.sign != velocity.sign || distance.abs() < itemExtent) {
      // Too slow to spin: just settle.
      return ScrollSpringSimulation(
        SpringDescription.withDampingRatio(mass: 1, stiffness: 60, ratio: 1),
        position.pixels,
        target,
        velocity,
        tolerance: tolerance,
      );
    }
    return FrictionSimulation.through(
      position.pixels,
      target,
      velocity,
      tolerance.velocity * velocity.sign,
    );
  }
}

/// Swings past the item a few times before it settles on it.
class PendulumScrollPhysics extends BouncingScrollPhysics {
  const PendulumScrollPhysics({required this.itemExtent, super.parent});

  static final _swing = SpringDescription.withDampingRatio(mass: 1, stiffness: 90, ratio: 0.22);

  final double itemExtent;

  @override
  PendulumScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      PendulumScrollPhysics(itemExtent: itemExtent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final tolerance = toleranceFor(position);
    final target = snapTarget(position, velocity, itemExtent);
    final isAtRest = (target - position.pixels).abs() < tolerance.distance &&
        velocity.abs() < tolerance.velocity;
    if (isAtRest) return null;
    return ScrollSpringSimulation(_swing, position.pixels, target, velocity, tolerance: tolerance);
  }
}
