import 'package:flutter/material.dart';

/// Gives [builder] an animation that runs from 0 to 1 over and over.
///
/// It stands still when the user has asked for less motion.
class LoopBuilder extends StatefulWidget {
  const LoopBuilder({super.key, required this.builder});

  static const period = Duration(seconds: 3);

  final Widget Function(BuildContext context, Animation<double> loop) builder;

  @override
  State<LoopBuilder> createState() => _LoopBuilderState();
}

class _LoopBuilderState extends State<LoopBuilder> with SingleTickerProviderStateMixin {
  late final AnimationController _loop;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this, duration: LoopBuilder.period, value: 0.35);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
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
  Widget build(BuildContext context) => widget.builder(context, _loop);
}
