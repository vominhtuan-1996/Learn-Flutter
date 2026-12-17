import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Rotates by dragging, keeps spinning when released, then settles into [idleSpin].
///
/// Every drag multiplies a new rotation onto the current matrix instead of adding to
/// x/y/z angles, so the surface always follows the finger and never hits gimbal lock.
class Trackball extends StatefulWidget {
  const Trackball({
    super.key,
    required this.builder,
    this.initial,
    this.idleSpin = Offset.zero,
  });

  final Widget Function(BuildContext context, Matrix4 rotation) builder;
  final Matrix4? initial;

  /// Pixels per second the ball turns by itself.
  final Offset idleSpin;

  static const double _radiansPerPixel = 0.009;

  /// Rotation that moves the near surface along a drag of [delta] pixels.
  static Matrix4 turn(Offset delta) => Matrix4.rotationX(delta.dy * _radiansPerPixel)
    ..multiply(Matrix4.rotationY(-delta.dx * _radiansPerPixel));

  @override
  State<Trackball> createState() => _TrackballState();
}

class _TrackballState extends State<Trackball> with SingleTickerProviderStateMixin {
  static const double _maxVelocity = 2500;

  /// Share of the extra speed left after one second.
  static const double _friction = 0.12;

  late final Ticker _ticker;
  late Matrix4 _rotation = widget.initial?.clone() ?? Matrix4.identity();
  late Offset _velocity = widget.idleSpin;
  Duration _last = Duration.zero;
  bool _reduceMotion = false;

  Offset get _idle => _reduceMotion ? Offset.zero : widget.idleSpin;

  @override
  void initState() {
    super.initState();
    // Not lazily: without any drag, dispose would be the first to create it, which throws.
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _velocity = _idle;
    if (_idle != Offset.zero) _spin();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _spin() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    setState(() => _rotation = Trackball.turn(_velocity * dt)..multiply(_rotation));
    _velocity = _idle + (_velocity - _idle) * math.pow(_friction, dt).toDouble();
    if (_idle == Offset.zero && _velocity.distance < 2) _ticker.stop();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanDown: (_) => _ticker.stop(),
        onPanCancel: () {
          if (_idle != Offset.zero) _spin();
        },
        onPanUpdate: (details) => setState(
          () => _rotation = Trackball.turn(details.delta)..multiply(_rotation),
        ),
        onPanEnd: (details) {
          _velocity = details.velocity.clampMagnitude(0, _maxVelocity).pixelsPerSecond;
          if (_reduceMotion) _velocity = Offset.zero;
          _spin();
        },
        child: widget.builder(context, _rotation),
      );
}
