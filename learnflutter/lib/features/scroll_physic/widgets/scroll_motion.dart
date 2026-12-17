import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Position and smoothed speed of a list, for effects that react to how it moves.
///
/// The speed eases in and out instead of jumping, so it also covers drags, and it keeps
/// notifying until it has died down after the list has stopped.
class ScrollMotion extends ChangeNotifier {
  ScrollMotion({required this.controller, required TickerProvider vsync}) {
    _ticker = vsync.createTicker(_onTick);
    controller.addListener(_onScroll);
  }

  /// How quickly [velocity] follows the real speed, per second.
  static const double _response = 11;
  static const double _restVelocity = 4;

  final ScrollController controller;
  late final Ticker _ticker;

  Duration _last = Duration.zero;
  double _lastPixels = 0;

  /// Logical pixels per second, positive towards the end of the list.
  double get velocity => _velocity;
  double _velocity = 0;

  /// Height of the finger within the viewport, or where it last was.
  double? touch;

  double get pixels => controller.hasClients ? controller.offset : 0;

  /// Negative above the start, positive below the end, 0 in between.
  double get overscroll {
    // During the first build the list has not been measured yet.
    if (!controller.hasClients || !controller.position.haveDimensions) return 0;
    final position = controller.position;
    return position.pixels -
        position.pixels.clamp(position.minScrollExtent, position.maxScrollExtent);
  }

  void _onScroll() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    notifyListeners();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    final pixels = this.pixels;
    if (dt > 0) {
      final speed = (pixels - _lastPixels) / dt;
      _velocity += (speed - _velocity) * (1 - math.exp(-_response * dt));
    }
    final hasStopped = pixels == _lastPixels && _velocity.abs() < _restVelocity;
    _lastPixels = pixels;
    if (hasStopped) {
      _velocity = 0;
      _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    controller.removeListener(_onScroll);
    _ticker.dispose();
    super.dispose();
  }
}
