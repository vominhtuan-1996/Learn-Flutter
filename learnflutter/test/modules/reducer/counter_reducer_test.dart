import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/reducer/counter_reducer.dart';

const _config = CounterConfig(min: -10, max: 10, historyLimit: 3, logLimit: 2);

CounterState _run(List<CounterAction> actions,
    {CounterConfig config = _config}) {
  var state = CounterState.initial(config);
  for (final action in actions) {
    state = counterReducer(state, action, config: config);
  }
  return state;
}

void main() {
  group('counterReducer', () {
    test('should add and subtract the given step', () {
      expect(_run([const Increment(5), const Decrement(2)]).value, 3);
    });

    test('should clamp increments and SetValue to the configured bounds', () {
      expect(_run([const Increment(50)]).value, 10);
      expect(_run([const SetValue(-99)]).value, -10);
    });

    test(
        'should return the same state instance when the value would not change',
        () {
      final atMax = _run([const SetValue(10)]);

      expect(
          identical(
              counterReducer(atMax, const Increment(), config: _config), atMax),
          isTrue);
    });

    test('should reset to the initial value', () {
      expect(_run([const Increment(4), const Reset()]).value, 0);
    });

    test('should undo and redo in order', () {
      final state = _run([const Increment(), const Increment(), const Undo()]);
      expect(state.value, 1);
      expect(state.canRedo, isTrue);

      expect(counterReducer(state, const Redo(), config: _config).value, 2);
    });

    test('should clear redo history after a new change', () {
      final state = _run([const Increment(), const Undo(), const Increment(3)]);

      expect(state.value, 3);
      expect(state.canRedo, isFalse);
    });

    test('should ignore Undo and Redo when history is empty', () {
      final initial = CounterState.initial(_config);

      expect(
          identical(
              counterReducer(initial, const Undo(), config: _config), initial),
          isTrue);
      expect(
          identical(
              counterReducer(initial, const Redo(), config: _config), initial),
          isTrue);
    });

    test('should keep at most historyLimit undo steps', () {
      final state = _run([for (var i = 0; i < 5; i++) const Increment()]);

      expect(state.past, [2, 3, 4]);
    });

    test('should keep only the latest logLimit actions', () {
      final state =
          _run([const Increment(), const Decrement(), const SetValue(7)]);

      expect(state.log, [const Decrement(), const SetValue(7)]);
    });

    test('should keep no history when historyLimit is 0', () {
      const noHistory = CounterConfig(historyLimit: 0);
      final state =
          _run([const Increment(), const Increment()], config: noHistory);

      expect(state.canUndo, isFalse);
    });
  });
}
