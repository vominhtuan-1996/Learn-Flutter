import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

const kCurveBezier = 'Bezier tuỳ chỉnh';
const kCurveSpring = 'Spring vật lý';

/// Preset curve. Giá trị > 1 (back/elastic/overshoot) = vượt đích rồi bật lại.
final kCurvePresets = <String, Curve>{
  'easeOutCubic': Curves.easeOutCubic,
  'easeOutBack': Curves.easeOutBack,
  'emphasized': Curves.easeInOutCubicEmphasized, // Material 3
  'easeOutExpo': Curves.easeOutExpo,
  'easeOutQuint': Curves.easeOutQuint,
  'decelerate': Curves.decelerate,
  'fastOutSlowIn': Curves.fastOutSlowIn,
  'slowMiddle': Curves.slowMiddle,
  'overshoot': const Cubic(0.34, 1.56, 0.64, 1),
  'anticipate': const Cubic(0.36, -0.4, 0.3, 1.2), // lùi nhẹ trước khi bật ra
  'elasticOut': Curves.elasticOut,
  'elastic mềm': const ElasticOutCurve(0.6),
  'bounceOut': Curves.bounceOut,
  'steps(4)': const StepsCurve(4),
  'linear': Curves.linear,
};

/// Curve từ lò xo thật (SpringSimulation), chuẩn hoá thời gian về [0,1] theo lúc lò xo đứng yên.
class SpringCurve extends Curve {
  final double dampingRatio;
  final double stiffness;
  late final SpringSimulation _sim = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: stiffness, ratio: dampingRatio),
    0,
    1,
    0,
  );

  /// Thời điểm cuối cùng lò xo còn lệch đích > 0.1% — dùng làm "1.0" của curve.
  late final double _settle = () {
    var last = 0.0;
    for (var t = 0.0; t <= 10; t += 0.005) {
      if ((_sim.x(t) - 1).abs() > 0.001) last = t;
    }
    return last.clamp(0.05, 10.0);
  }();

  SpringCurve({this.dampingRatio = 0.5, this.stiffness = 300});

  @override
  double transformInternal(double t) => _sim.x(t * _settle);
}

/// Nhảy bậc (giống CSS steps()) — để thấy curve không liên tục.
class StepsCurve extends Curve {
  final int steps;
  const StepsCurve(this.steps);

  @override
  double transformInternal(double t) => (t * steps).ceil() / steps;
}

/// Trạng thái chọn curve (preset / bezier / spring) — dùng chung cho các màn demo animation.
class CurveSettings {
  String name;
  // Cubic bezier tuỳ chỉnh (như CSS cubic-bezier). y cho phép vượt [0,1] để tạo overshoot.
  double bx1 = 0.2, by1 = 1.4, bx2 = 0.4, by2 = 1.0;
  double springDamping = 0.45;
  double springStiffness = 320;

  CurveSettings({this.name = 'easeOutBack'});

  Curve get curve => switch (name) {
        kCurveBezier => Cubic(bx1, by1, bx2, by2),
        kCurveSpring => SpringCurve(dampingRatio: springDamping, stiffness: springStiffness),
        _ => kCurvePresets[name]!,
      };
}

/// Chip chọn curve + preview chạy lặp + slider bezier/spring.
/// [onChanged] nhận closure để màn cha gọi setState.
class CurvePicker extends StatelessWidget {
  final CurveSettings settings;
  final double durationMs;
  final void Function(VoidCallback) onChanged;

  const CurvePicker({super.key, required this.settings, required this.durationMs, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final o = settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final c in [...kCurvePresets.keys, kCurveBezier, kCurveSpring])
              ChoiceChip(
                label: Text(c),
                avatar: c == kCurveBezier
                    ? const Icon(Icons.gesture, size: 16)
                    : c == kCurveSpring
                        ? const Icon(Icons.waves, size: 16)
                        : null,
                selected: o.name == c,
                onSelected: (_) => onChanged(() => o.name = c),
              ),
          ],
        ),
        const SizedBox(height: 8),
        CurvePreview(curve: o.curve, durationMs: durationMs),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          child: switch (o.name) {
            kCurveBezier => Column(
                children: [
                  _slider('x1', o.bx1, 0, 1, (v) => o.bx1 = v),
                  _slider('y1', o.by1, -1, 2, (v) => o.by1 = v),
                  _slider('x2', o.bx2, 0, 1, (v) => o.bx2 = v),
                  _slider('y2', o.by2, -1, 2, (v) => o.by2 = v),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SelectableText(
                      'cubic-bezier(${[o.bx1, o.by1, o.bx2, o.by2].map((v) => v.toStringAsFixed(2)).join(', ')})',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                ],
              ),
            kCurveSpring => Column(
                children: [
                  _slider('Damping', o.springDamping, 0.1, 1.5, (v) => o.springDamping = v),
                  _slider('Stiffness', o.springStiffness, 50, 1000, (v) => o.springStiffness = v, digits: 0),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Damping < 1: nảy · = 1: vừa khít · > 1: chậm, không nảy',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ),
                ],
              ),
            _ => const SizedBox(width: double.infinity),
          },
        ),
      ],
    );
  }

  Widget _slider(String label, double v, double min, double max, void Function(double) set, {int digits = 2}) => Row(
        children: [
          SizedBox(width: 80, child: Text(label)),
          Expanded(child: Slider(value: v, min: min, max: max, onChanged: (x) => onChanged(() => set(x)))),
          SizedBox(width: 48, child: Text(v.toStringAsFixed(digits), textAlign: TextAlign.end)),
        ],
      );
}

/// Vẽ đồ thị curve + chấm chạy lặp theo thời gian thật, kèm thanh ngang để thấy chuyển động.
class CurvePreview extends StatefulWidget {
  final Curve curve;
  final double durationMs;
  const CurvePreview({super.key, required this.curve, required this.durationMs});

  @override
  State<CurvePreview> createState() => CurvePreviewState();
}

class CurvePreviewState extends State<CurvePreview> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: _cycle)..repeat();

  // Chạy curve rồi nghỉ 40% để mắt kịp thấy điểm kết thúc.
  Duration get _cycle => Duration(milliseconds: (widget.durationMs * 1.4).round());

  @override
  void didUpdateWidget(covariant CurvePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.durationMs != widget.durationMs) {
      _c
        ..duration = _cycle
        ..repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = (_c.value / (1 / 1.4)).clamp(0.0, 1.0);
        final y = widget.curve.transform(t);
        return Row(
          children: [
            SizedBox(
              width: 140,
              height: 110,
              child: CustomPaint(painter: _CurvePainter(widget.curve, t, color)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(
                    builder: (_, c) => SizedBox(
                      height: 28,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: Center(child: Container(height: 2, color: Colors.black12)),
                          ),
                          Positioned(
                            left: (c.maxWidth - 24) * y,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Transform.scale(
                    scale: y.clamp(0.0, 2.0),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 48,
                      height: 24,
                      decoration:
                          BoxDecoration(color: color.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('t=${t.toStringAsFixed(2)}  y=${y.toStringAsFixed(2)}',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.grey)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CurvePainter extends CustomPainter {
  final Curve curve;
  final double t;
  final Color color;
  _CurvePainter(this.curve, this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Trục y từ -0.5 đến 1.5 để thấy overshoot / anticipate.
    const minY = -0.5, maxY = 1.5;
    Offset map(double x, double y) => Offset(x * size.width, size.height * (1 - (y - minY) / (maxY - minY)));

    final grid = Paint()
      ..color = Colors.black12
      ..strokeWidth = 1;
    canvas.drawRect(Offset.zero & size, grid..style = PaintingStyle.stroke);
    canvas.drawLine(map(0, 0), map(1, 0), grid);
    canvas.drawLine(map(0, 1), map(1, 1), grid);

    final path = Path()..moveTo(map(0, 0).dx, map(0, 0).dy);
    for (var i = 1; i <= 100; i++) {
      final x = i / 100;
      final p = map(x, curve.transform(x));
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(map(t, curve.transform(t)), 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CurvePainter old) => old.t != t || old.curve != curve || old.color != color;
}
