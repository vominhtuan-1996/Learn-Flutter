import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:learnflutter/shared/widgets/animations/curve_picker.dart';
import 'package:learnflutter/shared/widgets/buttons/app_button.dart';
import 'package:learnflutter/shared/widgets/buttons/app_swipe_button.dart';
import 'package:learnflutter/shared/widgets/buttons/hold_to_confirm_button.dart';
import 'package:learnflutter/shared/widgets/gestures/tap_builder/tap_animated_button_builder.dart';
import 'package:learnflutter/shared/widgets/gestures/tap_builder/tap_delayed_pressed_button_builder.dart';

/// Playground Button & Gesture: chỉnh option nút 3D / delayed-press trực tiếp,
/// gesture lab (tap / double / long / kéo / pinch / xoay, spring về chỗ cũ) có log sự kiện,
/// và các nút xác nhận dùng chung (AppButton, HoldToConfirm, Swipe).
class TapBuilderTestScreen extends StatefulWidget {
  const TapBuilderTestScreen({super.key});

  @override
  State<TapBuilderTestScreen> createState() => _TapBuilderTestScreenState();
}

class _TapBuilderTestScreenState extends State<TapBuilderTestScreen> {
  // AnimatedTapButtonBuilder
  double _tilt = 0.2;
  double _scale = 0.94;
  double _radius = 14;
  double _durationMs = 200;
  bool _glow = true;
  bool _enabled = true;
  TapHaptic _haptic = TapHaptic.medium;
  Color _bg = Colors.indigo;
  final _curve = CurveSettings(name: 'easeOutBack');
  int _taps = 0;

  // TapDelayedPressedButton
  double _minPressedMs = 500;
  double _delayedScale = 0.96;
  bool _delayedEnabled = true;
  DateTime? _downAt;
  String _pressedFor = '—';

  // AppButton
  bool _loading = false;

  final List<String> _log = [];

  void _update(VoidCallback fn) => setState(fn);

  void _addLog(String e) => setState(() {
        _log.insert(0, '${TimeOfDay.now().format(context)}  $e');
        if (_log.length > 30) _log.removeLast();
      });

  void _toast(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg), duration: const Duration(seconds: 1)),
    );

  @override
  Widget build(BuildContext context) {
    final onBg = _bg.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;
    return Scaffold(
      appBar: AppBar(title: const Text('Button & Gesture')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // ---------------------------------------------------------------- 3D
          const _Title(
              'Nút 3D — AnimatedTapButtonBuilder', 'Nghiêng theo điểm chạm, scale khi nhấn, glow từ ngón tay.'),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: AnimatedTapButtonBuilder(
                isEnabled: _enabled,
                background: _bg,
                borderRadius: _radius,
                tilt: _tilt,
                pressedScale: _scale,
                glow: _glow,
                glowColor: Colors.white,
                haptic: _haptic,
                duration: Duration(milliseconds: _durationMs.round()),
                curve: _curve.curve,
                onTap: () => setState(() => _taps++),
                onLongPress: () => _toast('Long press!'),
                padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt, color: onBg),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: Text(
                        _taps == 0 ? 'Chạm / giữ thử' : 'Đã chạm $_taps lần',
                        key: ValueKey(_taps),
                        style: TextStyle(color: onBg, fontWeight: FontWeight.w600, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _slider('Nghiêng', _tilt, 0, 0.6, (v) => _tilt = v, digits: 2),
          _slider('Scale nhấn', _scale, 0.8, 1, (v) => _scale = v, digits: 2),
          _slider('Bo góc', _radius, 0, 32, (v) => _radius = v),
          _slider('Thời gian', _durationMs, 50, 800, (v) => _durationMs = v, unit: 'ms'),
          const _Label('Màu nền'),
          Wrap(
            spacing: 10,
            children: [
              for (final c in [Colors.indigo, Colors.teal, Colors.deepOrange, Colors.black87, Colors.amber.shade300])
                _ColorDot(color: c, selected: _bg == c, onTap: () => _update(() => _bg = c)),
            ],
          ),
          const _Label('Rung'),
          SegmentedButton<TapHaptic>(
            showSelectedIcon: false,
            segments: [for (final h in TapHaptic.values) ButtonSegment(value: h, label: Text(h.name))],
            selected: {_haptic},
            onSelectionChanged: (v) => _update(() => _haptic = v.first),
          ),
          _switch('Glow', _glow, (v) => _glow = v),
          _switch('Bật (isEnabled)', _enabled, (v) => _enabled = v),
          const _Label('Curve nhấn / thả'),
          CurvePicker(settings: _curve, durationMs: _durationMs, onChanged: _update),

          const Divider(height: 40),
          // ---------------------------------------------------------- Delayed
          const _Title('Giữ pressed tối thiểu — TapDelayedPressedButton',
              'Tap thật nhanh vẫn thấy trạng thái nhấn đủ lâu, tránh nháy.'),
          const SizedBox(height: 16),
          Center(
            child: Listener(
              onPointerDown: (_) => _downAt = DateTime.now(),
              child: TapDelayedPressedButton(
                isEnabled: _delayedEnabled,
                minPressedDuration: Duration(milliseconds: _minPressedMs.round()),
                pressedScale: _delayedScale,
                borderRadius: 12,
                pressedColor: Colors.deepOrange,
                inactiveColor: Colors.orange.shade300,
                onPressed: () => setState(() {
                  final ms = _downAt == null ? 0 : DateTime.now().difference(_downAt!).inMilliseconds;
                  _pressedFor = 'callback sau $ms ms (ngón tay)';
                }),
                child: const Text('Tap nhanh thử', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(child: Text(_pressedFor, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          _slider('Tối thiểu', _minPressedMs, 0, 1500, (v) => _minPressedMs = v, unit: 'ms'),
          _slider('Scale nhấn', _delayedScale, 0.85, 1, (v) => _delayedScale = v, digits: 2),
          _switch('Bật (isEnabled)', _delayedEnabled, (v) => _delayedEnabled = v),

          const Divider(height: 40),
          // ---------------------------------------------------------- Gesture
          const _Title(
              'Gesture lab', 'Tap, double tap, long press, kéo, pinch, xoay 2 ngón — thả tay lò xo về chỗ cũ.'),
          const SizedBox(height: 12),
          _GestureLab(onEvent: _addLog),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Sự kiện', style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              TextButton(onPressed: _log.isEmpty ? null : () => setState(_log.clear), child: const Text('Xoá')),
            ],
          ),
          Container(
            height: 140,
            decoration:
                BoxDecoration(color: Colors.black.withValues(alpha: 0.04), borderRadius: BorderRadius.circular(8)),
            child: _log.isEmpty
                ? const Center(child: Text('Chưa có sự kiện', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _log.length,
                    itemBuilder: (_, i) => TweenAnimationBuilder<double>(
                      key: ValueKey('${_log.length - i}'),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 300),
                      builder: (_, t, c) => Opacity(
                        opacity: t,
                        child: Transform.translate(offset: Offset(-12 * (1 - t), 0), child: c),
                      ),
                      child: Text(_log[i], style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                    ),
                  ),
          ),

          const Divider(height: 40),
          // ---------------------------------------------------------- Confirm
          const _Title(
              'Nút xác nhận dùng chung', 'shared/widgets/buttons — giữ để xác nhận, trượt để xác nhận, AppButton.'),
          const SizedBox(height: 16),
          HoldToConfirmButton(label: 'Giữ để xoá tài khoản', onConfirmed: () => _toast('Đã xác nhận (giữ)')),
          const SizedBox(height: 16),
          AppSwipeButton(
            label: 'Trượt để thanh toán',
            onConfirm: () async {
              await Future.delayed(const Duration(milliseconds: 900)); // giả lập API
              return true;
            },
            onCompleted: () => _toast('Thanh toán thành công (trượt)'),
          ),
          const SizedBox(height: 16),
          _switch('AppButton loading', _loading, (v) => _loading = v),
          AppButton.primary(label: 'Primary', isLoading: _loading, onTap: () => _toast('Primary')),
          const SizedBox(height: 8),
          AppButton.secondary(label: 'Secondary', isLoading: _loading, onTap: () => _toast('Secondary')),
          const SizedBox(height: 8),
          AppButton.outline(label: 'Outline', isLoading: _loading, onTap: () => _toast('Outline')),
          const SizedBox(height: 8),
          AppButton.text(label: 'Text', enable: !_loading, onTap: () => _toast('Text')),
        ],
      ),
    );
  }

  Widget _slider(String label, double v, double min, double max, void Function(double) set,
          {String unit = '', int digits = 0}) =>
      Row(
        children: [
          SizedBox(width: 90, child: Text(label)),
          Expanded(child: Slider(value: v, min: min, max: max, onChanged: (x) => _update(() => set(x)))),
          SizedBox(width: 60, child: Text('${v.toStringAsFixed(digits)}$unit', textAlign: TextAlign.end)),
        ],
      );

  Widget _switch(String label, bool v, void Function(bool) set) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label),
        value: v,
        onChanged: (x) => _update(() => set(x)),
      );
}

/// Vùng thử gesture: 1 thẻ kéo / pinch / xoay được, thả tay thì spring về vị trí gốc.
class _GestureLab extends StatefulWidget {
  final ValueChanged<String> onEvent;
  const _GestureLab({required this.onEvent});

  @override
  State<_GestureLab> createState() => _GestureLabState();
}

class _GestureLabState extends State<_GestureLab> with SingleTickerProviderStateMixin {
  late final AnimationController _spring = AnimationController.unbounded(vsync: this)..addListener(_onSpring);
  Offset _offset = Offset.zero, _fromOffset = Offset.zero;
  double _scale = 1, _fromScale = 1;
  double _rotation = 0, _fromRotation = 0;
  Offset _startFocal = Offset.zero;
  Color _color = Colors.indigo;

  static final _springDesc = SpringDescription.withDampingRatio(mass: 1, stiffness: 260, ratio: 0.55);

  void _onSpring() {
    // _spring chạy 0 -> 1 (có thể vượt 1 = nảy); nội suy từ trạng thái lúc thả tay về gốc.
    final t = _spring.value;
    setState(() {
      _offset = Offset.lerp(_fromOffset, Offset.zero, t)!;
      _scale = _fromScale + (1 - _fromScale) * t;
      _rotation = _fromRotation * (1 - t);
    });
  }

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
        color: Colors.black.withValues(alpha: 0.02),
      ),
      clipBehavior: Clip.hardEdge,
      child: Center(
        child: GestureDetector(
          onTap: () {
            setState(() => _color = Colors.primaries[math.Random().nextInt(Colors.primaries.length)]);
            widget.onEvent('tap → đổi màu');
          },
          onDoubleTap: () {
            widget.onEvent('double tap → phóng to');
            _fromOffset = _offset;
            _fromRotation = _rotation;
            _fromScale = 1.6;
            _spring.animateWith(SpringSimulation(_springDesc, 0, 1, 0));
          },
          onLongPress: () => widget.onEvent('long press'),
          onScaleStart: (d) {
            _spring.stop();
            _startFocal = d.focalPoint - _offset;
            _fromScale = _scale;
            _fromRotation = _rotation;
            widget.onEvent('bắt đầu ${d.pointerCount} ngón');
          },
          onScaleUpdate: (d) => setState(() {
            _offset = d.focalPoint - _startFocal;
            _scale = (_fromScale * d.scale).clamp(0.4, 3.0);
            _rotation = _fromRotation + d.rotation;
          }),
          onScaleEnd: (d) {
            final v = d.velocity.pixelsPerSecond;
            widget.onEvent('thả: ${v.distance.round()} px/s, scale ${_scale.toStringAsFixed(2)}, '
                'xoay ${(_rotation * 180 / math.pi).round()}°');
            _fromOffset = _offset;
            _fromScale = _scale;
            _fromRotation = _rotation;
            // Vận tốc thả tay làm vận tốc đầu của lò xo — vuốt mạnh thì nảy mạnh hơn.
            final dist = _offset.distance;
            final initialVelocity = dist > 1 ? -(v.dx * _offset.dx + v.dy * _offset.dy) / (dist * dist) : 0.0;
            _spring.animateWith(SpringSimulation(_springDesc, 0, 1, initialVelocity));
          },
          child: Transform.translate(
            offset: _offset,
            child: Transform.rotate(
              angle: _rotation,
              child: Transform.scale(
                scale: _scale,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: _color,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(color: _color.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6))
                    ],
                  ),
                  child: const Icon(Icons.pan_tool_alt_outlined, color: Colors.white, size: 40),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final String title, desc;
  const _Title(this.title, this.desc);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(desc, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600)),
        ],
      );
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}

class _ColorDot extends StatelessWidget {
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _ColorDot({required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? Theme.of(context).colorScheme.primary : Colors.black12,
              width: selected ? 3 : 1,
            ),
          ),
        ),
      );
}
