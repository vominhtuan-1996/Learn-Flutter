import 'package:equatable/equatable.dart';

/// Giới hạn cho bộ đếm. Mọi giá trị đều bị kẹp (clamp) trong [min]..[max].
class CounterConfig extends Equatable {
  final int min;
  final int max;
  final int initialValue;

  /// Số bước undo tối đa được giữ; bước cũ nhất bị bỏ khi vượt.
  final int historyLimit;

  /// Số action gần nhất giữ trong [CounterState.log].
  final int logLimit;

  const CounterConfig({
    this.min = -100,
    this.max = 100,
    this.initialValue = 0,
    this.historyLimit = 20,
    this.logLimit = 10,
  })  : assert(min <= max),
        assert(initialValue >= min && initialValue <= max),
        assert(historyLimit >= 0),
        assert(logLimit >= 0);

  int clamp(int value) => value.clamp(min, max);

  @override
  List<Object?> get props => [min, max, initialValue, historyLimit, logLimit];
}

/// Action của bộ đếm. `sealed` để reducer bị trình biên dịch bắt xử lý đủ mọi loại.
sealed class CounterAction extends Equatable {
  const CounterAction();

  @override
  List<Object?> get props => [];
}

class Increment extends CounterAction {
  final int step;
  const Increment([this.step = 1]) : assert(step > 0);

  @override
  List<Object?> get props => [step];

  @override
  String toString() => 'Increment($step)';
}

class Decrement extends CounterAction {
  final int step;
  const Decrement([this.step = 1]) : assert(step > 0);

  @override
  List<Object?> get props => [step];

  @override
  String toString() => 'Decrement($step)';
}

class SetValue extends CounterAction {
  final int value;
  const SetValue(this.value);

  @override
  List<Object?> get props => [value];

  @override
  String toString() => 'SetValue($value)';
}

class Reset extends CounterAction {
  const Reset();

  @override
  String toString() => 'Reset';
}

class Undo extends CounterAction {
  const Undo();

  @override
  String toString() => 'Undo';
}

class Redo extends CounterAction {
  const Redo();

  @override
  String toString() => 'Redo';
}

/// State bất biến: giá trị hiện tại + ngăn xếp undo/redo + nhật ký action.
class CounterState extends Equatable {
  final int value;
  final List<int> past;
  final List<int> future;
  final List<CounterAction> log;

  const CounterState({
    required this.value,
    this.past = const [],
    this.future = const [],
    this.log = const [],
  });

  factory CounterState.initial(CounterConfig config) =>
      CounterState(value: config.initialValue);

  bool get canUndo => past.isNotEmpty;
  bool get canRedo => future.isNotEmpty;

  @override
  List<Object?> get props => [value, past, future, log];
}

/// Reducer thuần: cùng (state, action, config) luôn ra cùng state mới, không side effect.
///
/// Action không làm đổi giá trị (vd Increment khi đã chạm [CounterConfig.max]) trả về
/// đúng `state` cũ, để không tạo bước undo rỗng và hook không rebuild thừa.
CounterState counterReducer(
  CounterState state,
  CounterAction action, {
  CounterConfig config = const CounterConfig(),
}) {
  switch (action) {
    case Undo():
      if (!state.canUndo) return state;
      return CounterState(
        value: state.past.last,
        past: state.past.sublist(0, state.past.length - 1),
        future: [state.value, ...state.future],
        log: _appendLog(state.log, action, config),
      );
    case Redo():
      if (!state.canRedo) return state;
      return CounterState(
        value: state.future.first,
        past: _appendHistory(state.past, state.value, config),
        future: state.future.sublist(1),
        log: _appendLog(state.log, action, config),
      );
    case Increment(:final step):
      return _moveTo(state, state.value + step, action, config);
    case Decrement(:final step):
      return _moveTo(state, state.value - step, action, config);
    case SetValue(:final value):
      return _moveTo(state, value, action, config);
    case Reset():
      return _moveTo(state, config.initialValue, action, config);
  }
}

CounterState _moveTo(
  CounterState state,
  int target,
  CounterAction action,
  CounterConfig config,
) {
  final next = config.clamp(target);
  if (next == state.value) return state;
  return CounterState(
    value: next,
    past: _appendHistory(state.past, state.value, config),
    future: const [],
    log: _appendLog(state.log, action, config),
  );
}

List<int> _appendHistory(List<int> past, int value, CounterConfig config) {
  if (config.historyLimit == 0) return const [];
  final next = [...past, value];
  return next.length > config.historyLimit
      ? next.sublist(next.length - config.historyLimit)
      : next;
}

List<CounterAction> _appendLog(
  List<CounterAction> log,
  CounterAction action,
  CounterConfig config,
) {
  if (config.logLimit == 0) return const [];
  final next = [...log, action];
  return next.length > config.logLimit
      ? next.sublist(next.length - config.logLimit)
      : next;
}
