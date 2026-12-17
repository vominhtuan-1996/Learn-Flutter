import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Order and motion of a [LuxuryCardStackView].
///
/// Cards never leave the list: [turns] counts how many went to the back, and the view works out
/// which one is on top.
class LuxuryCardStackController extends ChangeNotifier {
  LuxuryCardStackController({required TickerProvider vsync})
      : _animation = AnimationController.unbounded(vsync: vsync) {
    _animation.addListener(_onTick);
  }

  static const Duration _turnDuration = Duration(milliseconds: 480);
  static const _spring = SpringDescription(mass: 1, stiffness: 360, damping: 32);
  static const double _throwDistance = 110;
  static const double _throwVelocity = 800;

  /// How far the cards below move up while the top one is only being dragged.
  static const double _dragAdvance = 0.35;

  final AnimationController _animation;
  _Motion _motion = _Motion.rest;

  int _turns = 0;
  Offset _drag = Offset.zero;
  Offset _start = Offset.zero;
  double _startAdvance = 0;

  /// Cards sent to the back so far. Negative after going backwards.
  int get turns => _turns;

  /// Offset of the top card while a finger holds it or while it springs back.
  Offset get drag => _drag;

  /// Where the departing card heads to.
  Offset get direction => _direction;
  Offset _direction = const Offset(1, 0);

  /// 0 = the top card is on top, 1 = it has reached the back of the deck.
  double get departure => _motion == _Motion.turn ? _animation.value.clamp(0.0, 1.0) : 0;

  /// How far the cards below have moved up one place, 0 to 1.
  double get advance {
    if (_motion == _Motion.turn) {
      return lerpDouble(_startAdvance, 1, Curves.easeInOut.transform(departure))!;
    }
    return _advanceOf(_drag);
  }

  bool get isTurning => _motion == _Motion.turn;

  static double _advanceOf(Offset drag) =>
      _dragAdvance * (drag.distance / _throwDistance).clamp(0.0, 1.0);

  void updateDrag(Offset delta) {
    if (isTurning) return;
    _motion = _Motion.rest;
    _animation.stop();
    _drag += delta;
    notifyListeners();
  }

  /// Ends a drag. Returns true when the card was thrown to the back.
  Future<bool> release(Offset velocity, {bool canTurn = true}) async {
    if (isTurning) return false;
    final thrown = _drag.distance > _throwDistance || velocity.distance > _throwVelocity;
    if (!thrown || !canTurn) {
      await _springBack(velocity);
      return false;
    }
    // A flick counts by its speed, a slow drag by its position.
    return next(direction: velocity.distance > _throwVelocity ? velocity : _drag);
  }

  /// Sends the top card to the back of the deck. Returns false when interrupted.
  Future<bool> next({Offset direction = const Offset(1, 0)}) async {
    if (isTurning) return false;
    _beginTurn(direction);
    return _run(to: 1, whenDone: () => _turns++);
  }

  /// Brings the last card back to the top.
  Future<bool> previous({Offset direction = const Offset(-1, 0)}) async {
    if (isTurning) return false;
    // The same move played backwards, so the deck has to be one step further first.
    _drag = Offset.zero;
    _turns--;
    _beginTurn(direction);
    return _run(from: 1, to: 0, whenDone: () {});
  }

  /// Puts the card reached after [turns] on top, without animating.
  void jumpTo(int turns) {
    _motion = _Motion.rest;
    _animation.stop();
    _drag = Offset.zero;
    _turns = turns;
    notifyListeners();
  }

  void _beginTurn(Offset direction) {
    _startAdvance = _advanceOf(_drag);
    _direction = direction.distance == 0 ? const Offset(1, 0) : direction / direction.distance;
    _motion = _Motion.turn;
  }

  Future<bool> _run({double from = 0, required double to, required VoidCallback whenDone}) async {
    _animation.value = from;
    try {
      await _animation.animateTo(to, duration: _turnDuration).orCancel;
    } on TickerCanceled {
      return false;
    }
    _motion = _Motion.rest;
    _drag = Offset.zero;
    whenDone();
    notifyListeners();
    return true;
  }

  Future<void> _springBack(Offset velocity) async {
    if (_drag == Offset.zero) return;
    _start = _drag;
    _motion = _Motion.spring;
    // One spring runs along the line back home: 1 = where it was released, 0 = home.
    final along = (velocity.dx * _start.dx + velocity.dy * _start.dy) / _start.distanceSquared;
    await _animation.animateWith(SpringSimulation(_spring, 1, 0, along)).orCancel.catchError(
          (Object _) {},
          test: (error) => error is TickerCanceled,
        );
    if (_motion != _Motion.spring) return;
    _motion = _Motion.rest;
    _drag = Offset.zero;
    notifyListeners();
  }

  void _onTick() {
    if (_motion == _Motion.spring) _drag = _start * _animation.value;
    notifyListeners();
  }

  @override
  void dispose() {
    _motion = _Motion.rest;
    _animation.dispose();
    super.dispose();
  }
}

enum _Motion { rest, spring, turn }
