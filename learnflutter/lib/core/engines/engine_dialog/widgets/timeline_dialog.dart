import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

enum AppTimelineStepStatus { pending, active, done, failed }

class AppTimelineStep {
  const AppTimelineStep(this.title, {this.description});

  final String title;
  final String? description;
}

/// Cập nhật trạng thái một bước — đẩy qua `Stream` (polling API / websocket).
class AppTimelineEvent {
  const AppTimelineEvent(this.step, this.status, {this.note, this.time});

  final int step;
  final AppTimelineStepStatus status;

  /// Ghi chú hiện dưới tiêu đề bước (vd mã tham chiếu, lý do lỗi).
  final String? note;

  /// Mặc định: thời điểm nhận event.
  final DateTime? time;
}

/// Dialog theo dõi tiến trình giao dịch theo từng bước, cập nhật realtime:
/// - Bước đang chạy có vòng sáng nhịp thở + cung xoay; xong → nền xanh + check tự vẽ;
///   lỗi → đỏ + X + rung lắc.
/// - Đường nối giữa các bước tô dần khi bước sau bắt đầu.
/// - Chip trạng thái tổng + đồng hồ thời gian đã trôi.
///
/// Trả về `true` nếu mọi bước hoàn tất, `false` nếu có bước lỗi, `null` nếu đóng giữa chừng.
class AppTimelineDialog extends StatefulWidget {
  const AppTimelineDialog({
    super.key,
    required this.steps,
    required this.events,
    this.title = 'Tiến trình giao dịch',
    this.accentColor = const Color(0xFF2563EB),
    this.playSound = true,
    this.haptics = true,
  });

  final List<AppTimelineStep> steps;
  final Stream<AppTimelineEvent> events;
  final String title;
  final Color accentColor;
  final bool playSound;
  final bool haptics;

  @override
  State<AppTimelineDialog> createState() => _AppTimelineDialogState();
}

class _AppTimelineDialogState extends State<AppTimelineDialog>
    with TickerProviderStateMixin {
  static const _done = Color(0xFF16A34A);
  static const _fail = Color(0xFFDC2626);

  late final List<AppTimelineStepStatus> _status =
      List.filled(widget.steps.length, AppTimelineStepStatus.pending);
  late final List<String?> _notes = List.filled(widget.steps.length, null);
  late final List<DateTime?> _times = List.filled(widget.steps.length, null);

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();
  StreamSubscription<AppTimelineEvent>? _sub;
  final _started = DateTime.now();
  Timer? _clock;

  bool get _allDone => _status.every((s) => s == AppTimelineStepStatus.done);
  bool get _failed => _status.contains(AppTimelineStepStatus.failed);
  bool get _finished => _allDone || _failed;

  @override
  void initState() {
    super.initState();
    _sub = widget.events.listen(_onEvent);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_finished) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) _pulse.stop();
  }

  void _onEvent(AppTimelineEvent e) {
    if (!mounted || e.step < 0 || e.step >= _status.length || _finished) return;
    setState(() {
      // A step going active/done implies all earlier steps are done.
      if (e.status != AppTimelineStepStatus.pending) {
        for (var i = 0; i < e.step; i++) {
          if (_status[i] != AppTimelineStepStatus.done) {
            _status[i] = AppTimelineStepStatus.done;
            _times[i] ??= DateTime.now();
          }
        }
      }
      _status[e.step] = e.status;
      _notes[e.step] = e.note ?? _notes[e.step];
      _times[e.step] = e.time ?? DateTime.now();
    });
    switch (e.status) {
      case AppTimelineStepStatus.done:
        if (_allDone) {
          DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
          DialogFeedback.play(DialogSound.success, enabled: widget.playSound);
        } else {
          DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
        }
      case AppTimelineStepStatus.failed:
        DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
        DialogFeedback.play(DialogSound.failed, enabled: widget.playSound);
      case AppTimelineStepStatus.active:
      case AppTimelineStepStatus.pending:
        break;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _clock?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final (chipText, chipColor) = _allDone
        ? ('Hoàn tất', _done)
        : _failed
            ? ('Thất bại', _fail)
            : ('Đang xử lý', widget.accentColor);
    final elapsed = DateTime.now().difference(_started);

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(
        _finished ? _allDone : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: chipColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  chipText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: chipColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.timer_outlined, size: 14, color: muted),
              const SizedBox(width: 4),
              Text(
                '${elapsed.inMinutes.toString().padLeft(2, '0')}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')}',
                style: TextStyle(
                  fontSize: 12,
                  color: muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < widget.steps.length; i++)
            _buildStep(i, text, muted),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _finished
                ? FilledButton(
                    key: const ValueKey('finish'),
                    onPressed: () => Navigator.of(context).pop(_allDone),
                    style: FilledButton.styleFrom(
                      backgroundColor: chipColor,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      _allDone ? 'Hoàn tất' : 'Đóng',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  )
                : SizedBox(
                    key: const ValueKey('hint'),
                    width: double.infinity,
                    child: Text(
                      'Bạn có thể đóng — giao dịch vẫn tiếp tục xử lý.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(int i, Color text, Color muted) {
    final status = _status[i];
    final step = widget.steps[i];
    final isLast = i == widget.steps.length - 1;
    final next = isLast ? null : _status[i + 1];
    // Connector fills once the next step has started.
    final connectorFilled =
        next != null && next != AppTimelineStepStatus.pending;
    final note = _notes[i];
    final time = _times[i];

    Widget node = SizedBox.square(
      dimension: 28,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, __) => TweenAnimationBuilder<double>(
          // Restart the mark draw whenever the status changes.
          key: ValueKey(status),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 450),
          builder: (_, t, __) => CustomPaint(
            painter: _NodePainter(
              status: status,
              accent: widget.accentColor,
              muted: muted,
              pulse: _pulse.value,
              mark: t,
            ),
          ),
        ),
      ),
    );
    if (status == AppTimelineStepStatus.failed) {
      node = node.animate().shakeX(hz: 5, amount: 4, duration: 450.ms);
    }

    return Stack(
      children: [
        // Connector: positioned from below the node to the bottom of this row,
        // fills in once the next step starts.
        if (!isLast)
          Positioned(
            left: 12.5,
            top: 32,
            bottom: 4,
            width: 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: muted.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  heightFactor: connectorFilled ? 1 : 0,
                  widthFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _done,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            node,
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 3, bottom: isLast ? 12 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 250),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  status == AppTimelineStepStatus.pending
                                      ? FontWeight.w500
                                      : FontWeight.w700,
                              color: status == AppTimelineStepStatus.pending
                                  ? muted
                                  : status == AppTimelineStepStatus.failed
                                      ? _fail
                                      : text,
                            ),
                            child: Text(step.title),
                          ),
                        ),
                        if (time != null)
                          Text(
                            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              fontSize: 11,
                              color: muted,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ).animate().fadeIn(duration: 250.ms),
                      ],
                    ),
                    if (step.description != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          step.description!,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ),
                    if (note != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          note,
                          key: ValueKey(note),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: status == AppTimelineStepStatus.failed
                                ? _fail
                                : widget.accentColor,
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 250.ms)
                            .slideY(begin: -0.3),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NodePainter extends CustomPainter {
  _NodePainter({
    required this.status,
    required this.accent,
    required this.muted,
    required this.pulse,
    required this.mark,
  });

  final AppTimelineStepStatus status;
  final Color accent, muted;
  final double pulse, mark;

  static const _done = Color(0xFF16A34A);
  static const _fail = Color(0xFFDC2626);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (status) {
      case AppTimelineStepStatus.pending:
        canvas.drawCircle(
          c,
          r - 3,
          stroke
            ..strokeWidth = 2
            ..color = muted.withValues(alpha: 0.4),
        );
      case AppTimelineStepStatus.active:
        // Breathing halo + rotating arc + solid core.
        canvas.drawCircle(
          c,
          r * (0.8 + 0.35 * pulse),
          Paint()..color = accent.withValues(alpha: 0.25 * (1 - pulse)),
        );
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r - 3),
          pulse * math.pi * 2,
          math.pi * 1.2,
          false,
          stroke
            ..strokeWidth = 2.5
            ..color = accent,
        );
        canvas.drawCircle(c, r * 0.3, Paint()..color = accent);
      case AppTimelineStepStatus.done:
        canvas.drawCircle(
          c,
          (r - 1) * Curves.easeOutBack.transform(mark.clamp(0.0, 1.0)),
          Paint()..color = _done,
        );
        _drawPath(
          canvas,
          Path()
            ..moveTo(c.dx - r * 0.38, c.dy + r * 0.02)
            ..lineTo(c.dx - r * 0.1, c.dy + r * 0.3)
            ..lineTo(c.dx + r * 0.4, c.dy - r * 0.28),
          ((mark - 0.3) / 0.7).clamp(0.0, 1.0),
          stroke
            ..strokeWidth = 2.6
            ..color = Colors.white,
        );
      case AppTimelineStepStatus.failed:
        canvas.drawCircle(c, r - 1, Paint()..color = _fail);
        final d = r * 0.3;
        final t = ((mark - 0.2) / 0.8).clamp(0.0, 1.0);
        stroke
          ..strokeWidth = 2.6
          ..color = Colors.white;
        _drawPath(
            canvas,
            Path()
              ..moveTo(c.dx - d, c.dy - d)
              ..lineTo(c.dx + d, c.dy + d),
            (t * 2).clamp(0.0, 1.0),
            stroke);
        _drawPath(
            canvas,
            Path()
              ..moveTo(c.dx + d, c.dy - d)
              ..lineTo(c.dx - d, c.dy + d),
            (t * 2 - 1).clamp(0.0, 1.0),
            stroke);
    }
  }

  void _drawPath(Canvas canvas, Path path, double t, Paint p) {
    if (t <= 0) return;
    final m = path.computeMetrics().first;
    canvas.drawPath(m.extractPath(0, m.length * t), p);
  }

  @override
  bool shouldRepaint(_NodePainter old) =>
      old.status != status || old.pulse != pulse || old.mark != mark;
}
