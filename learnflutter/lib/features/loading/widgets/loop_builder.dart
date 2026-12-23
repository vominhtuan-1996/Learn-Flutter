import 'package:flutter/material.dart';

/// Gives [builder] an animation that runs from 0 to 1 over and over.
///
/// It stands still when the user has asked for less motion.
class LoopBuilder extends StatefulWidget {
  const LoopBuilder({
    super.key,
    required this.builder,
    this.speed = 1,
    this.isPaused = false,
    this.isReversed = false,
  }) : assert(speed > 0);

  static const period = Duration(seconds: 3);

  final Widget Function(BuildContext context, Animation<double> loop) builder;

  /// 2 is twice as fast.
  final double speed;
  final bool isPaused;

  /// Runs from 1 to 0 instead.
  final bool isReversed;

  @override
  State<LoopBuilder> createState() => _LoopBuilderState();
}

class _LoopBuilderState extends State<LoopBuilder> with SingleTickerProviderStateMixin {
  late final AnimationController _loop;
  late final _reversed = ReverseAnimation(_loop);

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this, duration: _period, value: 0.35);
  }

  Duration get _period => LoopBuilder.period * (1 / widget.speed);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(LoopBuilder old) {
    super.didUpdateWidget(old);
    if (old.speed != widget.speed) {
      _loop
        ..stop() // It goes on from where it is, at the new speed.
        ..duration = _period;
    }
    _run();
  }

  void _run() {
    if (widget.isPaused || MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, widget.isReversed ? _reversed : _loop);
}
