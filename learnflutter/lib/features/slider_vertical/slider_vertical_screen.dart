import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/features/slider_vertical/progess_bar_custom.dart';
import 'package:learnflutter/features/slider_vertical/tab_render_widget.dart';

/// Value range presets for the demo.
enum SliderRange {
  percent('0 → 100', 0, 100),
  balance('-50 → 50', -50, 50);

  const SliderRange(this.label, this.min, this.max);
  final String label;
  final double min;
  final double max;
}

const _stepOptions = <double?>[null, 5, 10];
const _sliderHeight = 280.0;
const _rankAvatars = [
  'https://i.pravatar.cc/150?img=11',
  'https://i.pravatar.cc/150?img=12',
  'https://i.pravatar.cc/150?img=13',
  'https://i.pravatar.cc/150?img=14',
];

/// Three vertical sliders bound to one value: a custom [ProgressBar]
/// (native vertical axis), a Material [Slider] and a [TabRenderWidget]
/// (both turned with [RotatedBox], which rotates layout and touch too).
class SliderVerticalScreen extends StatefulWidget {
  const SliderVerticalScreen({super.key});

  @override
  State<SliderVerticalScreen> createState() => SliderVerticalScreenState();
}

class SliderVerticalScreenState extends State<SliderVerticalScreen> {
  SliderRange _range = SliderRange.percent;
  double? _step;
  bool _showLabel = true;
  bool _haptics = true;
  bool _jumpOnTap = true;
  double _value = 50;

  @visibleForTesting
  double get value => _value;

  int? get _divisions =>
      _step == null ? null : ((_range.max - _range.min) / _step!).round();

  double get _fraction => (_value - _range.min) / (_range.max - _range.min);

  /// Clamp to the range and round to the step (when one is set).
  double _snap(double v) {
    final clamped = v.clamp(_range.min, _range.max).toDouble();
    final step = _step;
    return step == null
        ? clamped
        : _range.min + ((clamped - _range.min) / step).round() * step;
  }

  /// Applies a value from the Material / Tab slider; clicks on each step.
  void _set(double raw) {
    final next = _snap(raw);
    if (next == _value) return;
    final atEnd = next == _range.min || next == _range.max;
    if (_haptics && (_step != null || atEnd)) {
      HapticFeedback.selectionClick();
    }
    setState(() => _value = next);
  }

  void _setRange(SliderRange range) => setState(() {
        // Keep the same relative position when switching range.
        final f = _fraction;
        _range = range;
        _value = _snap(range.min + f * (range.max - range.min));
      });

  String _format(double v) => v.round().toString();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Slider Vertical')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Text(_format(_value),
                key: const ValueKey('value-readout'), style: text.displaySmall),
          ),
          Center(
              child: Text('Cả 3 slider dùng chung một giá trị',
                  style: text.bodySmall)),
          const SizedBox(height: 16),
          SizedBox(
            height: _sliderHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _column(
                  'ProgressBar',
                  ProgressBar(
                    key: const ValueKey('progress-bar'),
                    axis: Axis.vertical,
                    value: _value,
                    min: _range.min,
                    max: _range.max,
                    divisions: _divisions,
                    barColor: scheme.primary,
                    thumbColor: scheme.tertiary,
                    thumbSize: 28,
                    strokeWidth: 10,
                    showLabel: _showLabel,
                    labelStyle: TextStyle(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                    labelBackground: scheme.primary,
                    labelFormatter: _format,
                    jumpOnTap: _jumpOnTap,
                    haptics: _haptics,
                    semanticLabel: 'Giá trị',
                    onChanged: (v) => setState(() => _value = v),
                  ),
                ),
                _column(
                  'Material Slider',
                  RotatedBox(
                    quarterTurns: 3,
                    child: Slider(
                      key: const ValueKey('material-slider'),
                      value: _value,
                      min: _range.min,
                      max: _range.max,
                      divisions: _divisions,
                      label: _showLabel ? _format(_value) : null,
                      onChanged: _set,
                    ),
                  ),
                ),
                _column(
                  'TabRenderWidget',
                  RotatedBox(
                    quarterTurns: 3,
                    child: SizedBox(
                      width: _sliderHeight - 40,
                      child: TabRenderWidget(
                        key: const ValueKey('tab-render'),
                        value: _fraction,
                        onChanged: (f) =>
                            _set(_range.min + f * (_range.max - _range.min)),
                        tabColor: scheme.primaryContainer,
                        thumbColor: scheme.primary,
                        thumbSize: 16,
                        avatarSide: AvatarSide.bottom,
                        avatarUrls: _rankAvatars,
                        tagColor: scheme.tertiary,
                        avatarSize: 40,
                        contentQuarterTurns: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _options(),
        ],
      ),
    );
  }

  Widget _column(String title, Widget slider) => Column(children: [
        Expanded(child: slider),
        const SizedBox(height: 8),
        Text(title, style: Theme.of(context).textTheme.labelSmall),
      ]);

  Widget _options() => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Khoảng giá trị'),
              const SizedBox(height: 6),
              SegmentedButton<SliderRange>(
                segments: [
                  for (final r in SliderRange.values)
                    ButtonSegment(value: r, label: Text(r.label))
                ],
                selected: {_range},
                onSelectionChanged: (s) => _setRange(s.first),
              ),
              const SizedBox(height: 12),
              const Text('Bước nhảy'),
              const SizedBox(height: 6),
              SegmentedButton<double?>(
                segments: [
                  for (final s in _stepOptions)
                    ButtonSegment(
                        value: s,
                        label: Text(s == null ? 'Liên tục' : '${s.round()}')),
                ],
                selected: {_step},
                onSelectionChanged: (s) => setState(() {
                  _step = s.first;
                  _value = _snap(_value);
                }),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hiện nhãn giá trị'),
                value: _showLabel,
                onChanged: (v) => setState(() => _showLabel = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Rung theo bước / ở hai đầu'),
                value: _haptics,
                onChanged: (v) => setState(() => _haptics = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Chạm để nhảy tới (ProgressBar)'),
                subtitle: const Text('Tắt: chỉ di chuyển theo quãng kéo'),
                value: _jumpOnTap,
                onChanged: (v) => setState(() => _jumpOnTap = v),
              ),
            ],
          ),
        ),
      );
}
