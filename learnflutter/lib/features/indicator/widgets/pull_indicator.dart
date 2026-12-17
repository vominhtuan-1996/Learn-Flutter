import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Everything an indicator needs to draw one frame.
class PullFrame {
  const PullFrame({
    required this.progress,
    this.isLoading = false,
    this.loop = 0,
    this.done = 0,
  });

  /// A whole refresh squeezed into [t] from 0 to 1: pull, load twice, finish.
  factory PullFrame.preview(double t) {
    if (t < 0.3) return PullFrame(progress: Curves.easeInOut.transform(t / 0.3));
    if (t < 0.75) return PullFrame(progress: 1, isLoading: true, loop: (t - 0.3) / 0.225 % 1);
    if (t < 0.95) return PullFrame(progress: 1, done: ((t - 0.75) / 0.1).clamp(0.0, 1.0));
    return PullFrame(progress: ((1 - t) / 0.05).clamp(0.0, 1.0), done: 1);
  }

  /// 0 = not pulled, 1 = far enough to start.
  final double progress;
  final bool isLoading;

  /// Repeats from 0 to 1 while loading, then stays where it stopped.
  final double loop;

  /// Goes from 0 to 1 once the work has finished.
  final double done;
}

typedef PullVisual = Widget Function(BuildContext context, PullFrame frame);

/// Moves [child] out of the way and shows [visual] in the gap.
///
/// Visuals stay stateless: the pull, the loading loop and the finish are all driven from here.
class PullIndicator extends StatefulWidget {
  const PullIndicator({
    super.key,
    required this.onRefresh,
    required this.visual,
    required this.child,
    this.height = 90,
    this.isTrailing = false,
  });

  final Future<void> Function() onRefresh;
  final PullVisual visual;
  final Widget child;

  /// Height of the gap while loading, and how far to pull before it starts.
  final double height;

  /// Pull up from the end of the list instead of down from its start.
  final bool isTrailing;

  @override
  State<PullIndicator> createState() => _PullIndicatorState();
}

class _PullIndicatorState extends State<PullIndicator> with TickerProviderStateMixin {
  late final AnimationController _loop;
  late final AnimationController _done;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _done = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  }

  @override
  void dispose() {
    _loop.dispose();
    _done.dispose();
    super.dispose();
  }

  void _onStateChanged(IndicatorStateChange change) {
    switch (change.newState) {
      case IndicatorState.armed:
        HapticFeedback.mediumImpact();
      case IndicatorState.loading:
        _done.value = 0;
        _loop.repeat();
      case IndicatorState.complete:
        _loop.stop();
        _done.forward(from: 0);
      case IndicatorState.idle:
        _loop.reset();
        _done.value = 0;
      case _:
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomRefreshIndicator(
      onRefresh: widget.onRefresh,
      offsetToArmed: widget.height,
      autoRebuild: false,
      trigger: widget.isTrailing ? IndicatorTrigger.trailingEdge : IndicatorTrigger.leadingEdge,
      durations: const RefreshIndicatorDurations(completeDuration: Duration(milliseconds: 700)),
      onStateChanged: _onStateChanged,
      builder: (context, child, controller) => ClipRect(
        child: AnimatedBuilder(
          animation: Listenable.merge([controller, _loop, _done]),
          builder: (context, child) {
            final gap = controller.value * widget.height;
            return Stack(
              children: [
                if (!controller.isIdle)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: widget.isTrailing ? null : 0,
                    bottom: widget.isTrailing ? 0 : null,
                    height: gap,
                    child: _buildVisual(context, controller),
                  ),
                Transform.translate(
                  offset: Offset(0, widget.isTrailing ? -gap : gap),
                  child: child,
                ),
              ],
            );
          },
          child: child,
        ),
      ),
      child: ScrollConfiguration(
        // Bouncing would move the list a second time, on top of the gap.
        behavior: ScrollConfiguration.of(context).copyWith(
          overscroll: false,
          physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
        ),
        child: widget.child,
      ),
    );
  }

  Widget _buildVisual(BuildContext context, IndicatorController controller) {
    final isDone = controller.isComplete || controller.isFinalizing;
    return Semantics(
      liveRegion: true,
      label: controller.isLoading
          ? 'Đang tải'
          : isDone
              ? 'Đã xong'
              : null,
      child: ClipRect(
        // Always laid out at full height, so nothing is squeezed while the gap opens.
        child: OverflowBox(
          minHeight: widget.height,
          maxHeight: widget.height,
          child: Center(
            child: widget.visual(
              context,
              PullFrame(
                progress: controller.value.clamp(0.0, 1.0),
                isLoading: controller.isLoading,
                loop: _loop.value,
                done: isDone ? _done.value : 0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
