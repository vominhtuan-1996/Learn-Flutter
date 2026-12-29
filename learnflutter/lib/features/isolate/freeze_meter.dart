import 'package:flutter/scheduler.dart';

/// Measures how long the screen stood still: the longest time between two frames.
class FreezeMeter {
  FreezeMeter(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onFrame);
  }

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  Duration _longest = Duration.zero;

  void _onFrame(Duration elapsed) {
    final gap = elapsed - _last;
    if (gap > _longest) _longest = gap;
    _last = elapsed;
  }

  /// Runs [work] and tells how long it took and how long the screen froze meanwhile.
  Future<({T result, Duration time, Duration freeze})> watch<T>(Future<T> Function() work) async {
    _last = _longest = Duration.zero;
    _ticker.start();
    try {
      // Lets the screen show that it is busy, before work that may block it.
      await SchedulerBinding.instance.endOfFrame;
      final watch = Stopwatch()..start();
      final result = await work();
      watch.stop();
      // The gap only shows once the next frame is there.
      await SchedulerBinding.instance.endOfFrame;
      return (result: result, time: watch.elapsed, freeze: _longest);
    } finally {
      if (_ticker.isActive) _ticker.stop();
    }
  }

  void dispose() => _ticker.dispose();
}
