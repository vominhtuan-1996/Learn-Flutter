import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:learnflutter/features/reducer/counter_reducer.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/base_loading.dart';

const _config =
    CounterConfig(min: -50, max: 50, historyLimit: 20, logLimit: 10);
const _steps = [1, 5, 10];

/// Demo `useReducer` (flutter_hooks): state bất biến, action có payload, giới hạn min/max,
/// undo/redo và nhật ký action. Logic nằm ở [counterReducer], màn hình chỉ dispatch.
class ReducerScreen extends HookWidget {
  const ReducerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = useReducer<CounterState, CounterAction>(
      (state, action) => counterReducer(state, action, config: _config),
      initialState: CounterState.initial(_config),
      initialAction: const Reset(),
    );
    final step = useState(_steps.first);
    final input = useTextEditingController();
    final inputError = useState<String?>(null);
    final state = store.state;
    final theme = Theme.of(context);

    void submitValue() {
      final value = int.tryParse(input.text.trim());
      if (value == null) {
        inputError.value = 'Nhập số nguyên';
        return;
      }
      inputError.value = null;
      store.dispatch(SetValue(value));
      input.clear();
    }

    return BaseLoading(
      appBar: AppBar(title: const Text('Reducer Counter')),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Text('${state.value}', style: theme.textTheme.displayLarge),
          ),
          Center(
            child: Text(
              'Giới hạn ${_config.min} … ${_config.max}',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: SegmentedButton<int>(
              segments: [
                for (final s in _steps)
                  ButtonSegment(value: s, label: Text('±$s')),
              ],
              selected: {step.value},
              onSelectionChanged: (selection) => step.value = selection.first,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: 'Giảm ${step.value}',
                icon: const Icon(Icons.remove),
                onPressed: state.value > _config.min
                    ? () => store.dispatch(Decrement(step.value))
                    : null,
              ),
              const SizedBox(width: 24),
              IconButton.filled(
                tooltip: 'Tăng ${step.value}',
                icon: const Icon(Icons.add),
                onPressed: state.value < _config.max
                    ? () => store.dispatch(Increment(step.value))
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.undo),
                label: Text('Undo (${state.past.length})'),
                onPressed:
                    state.canUndo ? () => store.dispatch(const Undo()) : null,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.redo),
                label: Text('Redo (${state.future.length})'),
                onPressed:
                    state.canRedo ? () => store.dispatch(const Redo()) : null,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset'),
                onPressed: state.value != _config.initialValue
                    ? () => store.dispatch(const Reset())
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  keyboardType:
                      const TextInputType.numberWithOptions(signed: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Đặt giá trị',
                    helperText: 'Ngoài giới hạn sẽ bị kẹp về min/max',
                    errorText: inputError.value,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => submitValue(),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FilledButton(
                  onPressed: submitValue,
                  child: const Text('Set'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Nhật ký action (${state.log.length}/${_config.logLimit})',
            style: theme.textTheme.titleSmall,
          ),
          if (state.log.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Chưa có action nào'),
            ),
          for (final action in state.log.reversed)
            ListTile(
              dense: true,
              leading: const Icon(Icons.bolt, size: 18),
              title: Text(action.toString()),
            ),
        ],
      ),
    );
  }
}
