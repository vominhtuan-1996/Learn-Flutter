import 'package:flutter/scheduler.dart';

/// Singleton Ticker toàn cục - 1 ticker duy nhất cho toàn app.
/// Tự chạy khi có listener đầu tiên và tự dừng khi không còn listener nào.
class CoreTicker {
  static final CoreTicker _instance = CoreTicker._();
  factory CoreTicker() => _instance;
  CoreTicker._();

  final _listeners = <Object, void Function(double dt)>{};
  Duration _last = Duration.zero;

  // Không gắn với TickerProvider của màn hình nào: màn hình đó đóng thì ticker chết theo.
  late final Ticker _ticker = Ticker(_onTick, debugLabel: 'CoreTicker');

  /// Đăng ký listener với một key định danh (để có thể remove sau này).
  void add(Object key, void Function(double dt) listener) {
    _listeners[key] = listener;
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  /// Gỡ listener theo key - gọi trong dispose() để tránh memory leak.
  void remove(Object key) {
    _listeners.remove(key);
    if (_listeners.isEmpty) _ticker.stop();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;

    // Tạo bản sao để tránh concurrent modification
    for (final listener in List.of(_listeners.values)) {
      listener(dt);
    }
  }
}
