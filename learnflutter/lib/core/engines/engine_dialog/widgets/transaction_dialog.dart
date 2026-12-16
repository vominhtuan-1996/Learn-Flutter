import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Trạng thái giao dịch — quyết định màu, icon, hiệu ứng và nút mặc định.
enum AppTransactionStatus { success, failed, pending }

extension AppTransactionStatusX on AppTransactionStatus {
  Color get accent => switch (this) {
        AppTransactionStatus.success => const Color(0xFF16A34A),
        AppTransactionStatus.failed => const Color(0xFFDC2626),
        AppTransactionStatus.pending => const Color(0xFFF59E0B),
      };

  String get defaultTitle => switch (this) {
        AppTransactionStatus.success => 'Giao dịch thành công',
        AppTransactionStatus.failed => 'Giao dịch thất bại',
        AppTransactionStatus.pending => 'Giao dịch đang xử lý',
      };

  String get defaultDoneText => switch (this) {
        AppTransactionStatus.success => 'Hoàn tất',
        AppTransactionStatus.failed => 'Đóng',
        AppTransactionStatus.pending => 'Đã hiểu',
      };
}

/// Dialog kết quả giao dịch kiểu fintech hiện đại (thành công / thất bại / đang xử lý):
/// - Card 3D lật vào (perspective rotateX), nghiêng theo cảm biến + kéo tay, có vệt sáng gloss.
/// - Icon theo trạng thái: check tự vẽ + sparkle burst / X tự vẽ + rung lắc / đồng hồ + vòng xoay.
/// - Số tiền đếm tăng dần, biên lai dạng vé (notch + đường gạch đứt).
///
/// Tôn trọng "Reduce Motion" của hệ thống: tắt sparkle, tilt và rút ngắn animation.
class AppTransactionDialog extends StatefulWidget {
  const AppTransactionDialog({
    super.key,
    required this.amount,
    this.status = AppTransactionStatus.success,
    this.currency = '₫',
    this.title,
    this.subtitle,
    this.message,
    this.details = const [],
    this.transactionId,
    this.accentColor,
    this.doneText,
    this.shareText = 'Chia sẻ',
    this.retryText = 'Thử lại',
    this.onDone,
    this.onShare,
    this.onRetry,
    this.showConfetti = true,
    this.enableTilt = true,
  });

  final num amount;
  final AppTransactionStatus status;
  final String currency;

  /// Null → tiêu đề mặc định theo [status].
  final String? title;
  final String? subtitle;

  /// Ghi chú nổi bật trong khung màu — lý do thất bại, thông báo chờ xử lý...
  final String? message;

  /// Các dòng chi tiết: (nhãn, giá trị), vd `('Người nhận', 'NGUYEN VAN A')`.
  final List<(String, String)> details;

  /// Mã giao dịch — tap để copy.
  final String? transactionId;

  /// Null → màu mặc định theo [status].
  final Color? accentColor;
  final String? doneText;
  final String shareText;
  final String retryText;
  final VoidCallback? onDone;

  /// Nút phụ khi success — null → ẩn.
  final VoidCallback? onShare;

  /// Nút phụ khi failed — null → ẩn.
  final VoidCallback? onRetry;

  /// Sparkle burst (chỉ khi success).
  final bool showConfetti;

  /// Nghiêng card theo cảm biến / kéo tay.
  final bool enableTilt;

  @override
  State<AppTransactionDialog> createState() => _AppTransactionDialogState();
}

class _AppTransactionDialogState extends State<AppTransactionDialog>
    with TickerProviderStateMixin {
  // ponytail: one controller + Intervals orchestrates the whole entrance.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  late final Animation<double> _flip = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
  );
  late final Animation<double> _checkCircle = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.2, 0.5, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _checkMark = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.42, 0.62, curve: Curves.easeOut),
  );
  late final Animation<double> _rings = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
  );
  late final Animation<double> _amount = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.45, 0.9, curve: Curves.easeOutCubic),
  );

  /// Loops forever while pending (clock hand + spinner).
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final Animation<double> _shake = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.55, 0.85),
  );

  AppTransactionStatus get _status => widget.status;
  Color get _accent => widget.accentColor ?? _status.accent;
  bool get _sparkle =>
      widget.showConfetti && _status == AppTransactionStatus.success;

  StreamSubscription<AccelerometerEvent>? _sensorSub;
  Offset _sensorTilt = Offset.zero; // radians (x = rotateY, y = rotateX)
  Offset _dragTilt = Offset.zero;
  bool _reduceMotion = false;

  static const _maxTilt = 0.22;

  // Ticket notch follows the dashed divider, whatever the content height.
  final _cardKey = GlobalKey();
  final _dividerKey = GlobalKey();
  double _notchY = 0;

  void _measureNotch() {
    final card = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final divider =
        _dividerKey.currentContext?.findRenderObject() as RenderBox?;
    if (card == null || divider == null || !card.hasSize) return;
    final y = divider.localToGlobal(Offset.zero, ancestor: card).dy;
    if ((y - _notchY).abs() > 0.5) setState(() => _notchY = y);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (_intro.status != AnimationStatus.dismissed) return;
    _reduceMotion = reduce;
    _start();
  }

  void _start() {
    switch (_status) {
      case AppTransactionStatus.success:
        HapticFeedback.mediumImpact();
      case AppTransactionStatus.failed:
        HapticFeedback.heavyImpact();
      case AppTransactionStatus.pending:
        HapticFeedback.lightImpact();
    }
    if (_reduceMotion) {
      _intro.value = 1;
      return;
    }
    _intro.forward();
    if (_status == AppTransactionStatus.pending) _loop.repeat();
    if (_sparkle) {
      Future.delayed(const Duration(milliseconds: 720), () {
        if (mounted) _confetti.forward();
      });
    }
    if (widget.enableTilt) {
      _sensorSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          // Gravity vector → tilt, low-pass filtered so the card floats instead of jittering.
          final target = Offset(
            (-e.x / 9.8 * _maxTilt).clamp(-_maxTilt, _maxTilt),
            ((e.y / 9.8 - 0.6) * _maxTilt).clamp(-_maxTilt, _maxTilt),
          );
          setState(() => _sensorTilt = Offset.lerp(_sensorTilt, target, 0.12)!);
        },
        onError: (_) => _sensorSub?.cancel(), // simulator / no sensor
        cancelOnError: true,
      );
    }
  }

  @override
  void dispose() {
    _sensorSub?.cancel();
    _intro.dispose();
    _confetti.dispose();
    _loop.dispose();
    super.dispose();
  }

  void _close(VoidCallback? then) {
    Navigator.of(context).pop();
    then?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tilt = Offset(
      (_sensorTilt.dx + _dragTilt.dx).clamp(-_maxTilt, _maxTilt),
      (_sensorTilt.dy + _dragTilt.dy).clamp(-_maxTilt, _maxTilt),
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              GestureDetector(
                onPanUpdate: widget.enableTilt && !_reduceMotion
                    ? (d) => setState(() => _dragTilt = Offset(
                          (_dragTilt.dx + d.delta.dx / 300)
                              .clamp(-_maxTilt, _maxTilt),
                          (_dragTilt.dy - d.delta.dy / 300)
                              .clamp(-_maxTilt, _maxTilt),
                        ))
                    : null,
                onPanEnd: (_) => setState(() => _dragTilt = Offset.zero),
                child: AnimatedBuilder(
                  animation: _flip,
                  builder: (context, child) {
                    final t = _flip.value;
                    return Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: TweenAnimationBuilder<Offset>(
                        tween: Tween(end: tilt),
                        duration: const Duration(milliseconds: 180),
                        builder: (context, tl, child) => Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0015)
                            ..rotateX((1 - t) * -1.1 + tl.dy)
                            ..rotateY(tl.dx)
                            ..scaleByDouble(
                                0.85 + 0.15 * t, 0.85 + 0.15 * t, 1, 1),
                          child: _buildCard(isDark, tl),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_sparkle && !_reduceMotion)
                Positioned(
                  top: 80, // check mark centre
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _confetti,
                      builder: (_, __) => CustomPaint(
                        size: Size.zero,
                        painter: _SparkleBurstPainter(
                          _confetti.value,
                          _accent,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(bool isDark, Offset tilt) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureNotch();
    });

    return ClipPath(
      clipper: _TicketClipper(notchY: _notchY, notchRadius: 12),
      child: Container(
        key: _cardKey,
        decoration: BoxDecoration(
          color: cardColor,
          boxShadow: [
            BoxShadow(
              color: _accent.withValues(alpha: 0.25),
              blurRadius: 40,
              offset: Offset(-tilt.dx * 60, 20 - tilt.dy * 60),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Accent glow header
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: const Alignment(0, -0.2),
                    colors: [
                      _accent.withValues(alpha: isDark ? 0.25 : 0.12),
                      cardColor.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildCheck(),
                  const SizedBox(height: 18),
                  Text(
                    widget.title ?? _status.defaultTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedBuilder(
                    animation: _amount,
                    builder: (_, __) => Text(
                      '${_formatAmount(widget.amount * _amount.value)} ${widget.currency}',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        // Failed: money did not move — muted + struck through.
                        color: _status == AppTransactionStatus.failed
                            ? mutedColor
                            : textColor,
                        decoration: _status == AppTransactionStatus.failed
                            ? TextDecoration.lineThrough
                            : null,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (widget.subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: mutedColor),
                    ),
                  ],
                  if (widget.message != null) ...[
                    const SizedBox(height: 16),
                    _buildMessage(isDark),
                  ],
                  const SizedBox(height: 22),
                  CustomPaint(
                    key: _dividerKey,
                    size: const Size(double.infinity, 1),
                    painter: _DashPainter(mutedColor.withValues(alpha: 0.4)),
                  ),
                  const SizedBox(height: 16),
                  ..._buildDetails(textColor, mutedColor),
                  const SizedBox(height: 20),
                  _buildActions(),
                ],
              ),
            ),
            // Gloss highlight following the tilt — sells the 3D.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-1 + tilt.dx * 6, -1 + tilt.dy * 6),
                      end: Alignment(1 + tilt.dx * 6, 1 + tilt.dy * 6),
                      colors: [
                        Colors.white.withValues(alpha: 0),
                        Colors.white.withValues(alpha: isDark ? 0.06 : 0.35),
                        Colors.white.withValues(alpha: 0),
                      ],
                      stops: const [0.35, 0.5, 0.65],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheck() {
    return SizedBox(
      width: 96,
      height: 96,
      child: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        builder: (_, __) {
          // Failed: decaying horizontal shake — the "nope" head-shake.
          final p = _shake.value;
          final dx = _status == AppTransactionStatus.failed && p > 0 && p < 1
              ? math.sin(p * math.pi * 6) * 8 * (1 - p)
              : 0.0;
          return Transform.translate(
            offset: Offset(dx, 0),
            child: CustomPaint(
              painter: _StatusIconPainter(
                status: _status,
                color: _accent,
                circle: _checkCircle.value,
                mark: _checkMark.value,
                rings: _rings.value,
                loop: _loop.value,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessage(bool isDark) {
    final icon = switch (_status) {
      AppTransactionStatus.success => Icons.check_circle_outline_rounded,
      AppTransactionStatus.failed => Icons.error_outline_rounded,
      AppTransactionStatus.pending => Icons.schedule_rounded,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.message!,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: isDark ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDetails(Color textColor, Color mutedColor) {
    final rows = <Widget>[
      for (final (label, value) in widget.details)
        _DetailRow(
            label: label,
            value: value,
            textColor: textColor,
            mutedColor: mutedColor),
      if (widget.transactionId != null)
        _DetailRow(
          label: 'Mã giao dịch',
          value: widget.transactionId!,
          textColor: textColor,
          mutedColor: mutedColor,
          trailing: Icon(Icons.copy_rounded, size: 14, color: mutedColor),
          onTap: () {
            Clipboard.setData(ClipboardData(text: widget.transactionId!));
            HapticFeedback.selectionClick();
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(content: Text('Đã sao chép mã giao dịch')),
            );
          },
        ),
    ];
    if (_reduceMotion) return rows;
    return rows
        .animate(interval: 60.ms, delay: 900.ms)
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.3, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _buildActions() {
    final done = FilledButton(
      onPressed: () => _close(widget.onDone),
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(widget.doneText ?? _status.defaultDoneText,
          style: const TextStyle(fontWeight: FontWeight.w700)),
    );
    final (VoidCallback?, IconData, String) secondary = switch (_status) {
      AppTransactionStatus.success => (
          widget.onShare,
          Icons.ios_share_rounded,
          widget.shareText
        ),
      AppTransactionStatus.failed => (
          widget.onRetry == null ? null : () => _close(widget.onRetry),
          Icons.refresh_rounded,
          widget.retryText,
        ),
      AppTransactionStatus.pending => (null, Icons.close, ''),
    };
    if (secondary.$1 == null) return done;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: secondary.$1,
            icon: Icon(secondary.$2, size: 18),
            label: Text(secondary.$3),
            style: OutlinedButton.styleFrom(
              foregroundColor: _accent,
              side: BorderSide(color: _accent.withValues(alpha: 0.5)),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: done),
      ],
    );
  }
}

/// `1250000.4` → `1.250.000` (VN thousand separator, no decimals).
String _formatAmount(num v) => v
    .round()
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.textColor,
    required this.mutedColor,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String value;
  final Color textColor;
  final Color mutedColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Text(label, style: TextStyle(fontSize: 13, color: mutedColor)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 6), trailing!],
          ],
        ),
      ),
    );
  }
}

// ── Painters ───────────────────────────────────────────────────────────────

class _StatusIconPainter extends CustomPainter {
  _StatusIconPainter({
    required this.status,
    required this.color,
    required this.circle,
    required this.mark,
    required this.rings,
    required this.loop,
  });

  final AppTransactionStatus status;
  final Color color;
  final double circle, mark, rings, loop;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 * 0.62;

    if (status == AppTransactionStatus.pending) {
      _paintSpinner(canvas, c, r);
    } else {
      _paintRipples(canvas, c, r);
    }

    // Filled disc pops in with overshoot
    final scale =
        Curves.elasticOut.transform(circle.clamp(0.0, 1.0)) * circle.sign;
    canvas.drawCircle(
      c,
      r * scale,
      Paint()
        ..shader = RadialGradient(
          colors: [Color.lerp(color, Colors.white, 0.25)!, color],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    if (mark <= 0) return;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;

    switch (status) {
      case AppTransactionStatus.success:
        _drawProgress(
          canvas,
          Path()
            ..moveTo(c.dx - r * 0.42, c.dy + r * 0.02)
            ..lineTo(c.dx - r * 0.1, c.dy + r * 0.34)
            ..lineTo(c.dx + r * 0.46, c.dy - r * 0.3),
          mark,
          stroke,
        );
      case AppTransactionStatus.failed:
        // Two strokes drawn one after the other.
        final d = r * 0.34;
        _drawProgress(
          canvas,
          Path()
            ..moveTo(c.dx - d, c.dy - d)
            ..lineTo(c.dx + d, c.dy + d),
          (mark * 2).clamp(0.0, 1.0),
          stroke,
        );
        _drawProgress(
          canvas,
          Path()
            ..moveTo(c.dx + d, c.dy - d)
            ..lineTo(c.dx - d, c.dy + d),
          (mark * 2 - 1).clamp(0.0, 1.0),
          stroke,
        );
      case AppTransactionStatus.pending:
        // Clock: face fades in, minute hand sweeps with the loop.
        final face = r * 0.5;
        stroke.strokeWidth = r * 0.11;
        stroke.color = Colors.white.withValues(alpha: mark);
        canvas.drawCircle(c, face, stroke);
        final minute = loop * math.pi * 2 - math.pi / 2;
        canvas.drawLine(
          c,
          c + Offset(math.cos(minute), math.sin(minute)) * face * 0.72,
          stroke,
        );
        canvas.drawLine(c, c + Offset(face * 0.45, 0), stroke);
    }
  }

  void _drawProgress(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    final metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
  }

  void _paintRipples(Canvas canvas, Offset c, double r) {
    for (var i = 0; i < 2; i++) {
      final p = (rings - i * 0.25).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      canvas.drawCircle(
        c,
        r * (1 + p * 0.65),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: (1 - p) * 0.5),
      );
    }
  }

  /// Rotating gradient arc + soft breathing halo around the disc.
  void _paintSpinner(Canvas canvas, Offset c, double r) {
    final appear = circle.clamp(0.0, 1.0);
    if (appear <= 0) return;
    final breathe = 0.5 + 0.5 * math.sin(loop * math.pi * 2);
    canvas.drawCircle(
      c,
      r * (1.18 + 0.08 * breathe),
      Paint()..color = color.withValues(alpha: 0.12 * appear),
    );
    final rect = Rect.fromCircle(center: c, radius: r * 1.32);
    canvas.drawArc(
      rect,
      loop * math.pi * 2,
      math.pi * 1.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [color.withValues(alpha: 0), color.withValues(alpha: appear)],
          stops: const [0.0, 0.6],
          transform: GradientRotation(loop * math.pi * 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_StatusIconPainter old) =>
      old.circle != circle ||
      old.mark != mark ||
      old.rings != rings ||
      old.loop != loop ||
      old.status != status ||
      old.color != color;
}

enum _SparkKind { star, glow, streak }

class _Spark {
  _Spark(math.Random rnd, this.kind)
      : angle = rnd.nextDouble() * math.pi * 2,
        distance = switch (kind) {
          _SparkKind.streak => 90 + rnd.nextDouble() * 60,
          _ => 60 + rnd.nextDouble() * 110,
        },
        size = switch (kind) {
          _SparkKind.star => 7 + rnd.nextDouble() * 9,
          _SparkKind.glow => 3 + rnd.nextDouble() * 5,
          _SparkKind.streak => 14 + rnd.nextDouble() * 14,
        },
        delay = rnd.nextDouble() * 0.18,
        phase = rnd.nextDouble() * math.pi * 2,
        spin = (rnd.nextDouble() - 0.5) * 3,
        tone = rnd.nextInt(4);

  final _SparkKind kind;
  final double angle, distance, size, delay, phase, spin;

  /// 0 accent, 1 light accent, 2 white, 3 gold.
  final int tone;
}

/// Radial sparkle burst: stars twinkle, glows float, streaks shoot out — tinted by the accent.
class _SparkleBurstPainter extends CustomPainter {
  _SparkleBurstPainter(this.t, this.accent);

  final double t;
  final Color accent;

  // ponytail: fixed seed — same burst every time, no per-frame allocation.
  static final _rnd = math.Random(11);
  static final _sparks = [
    for (var i = 0; i < 18; i++) _Spark(_rnd, _SparkKind.star),
    for (var i = 0; i < 22; i++) _Spark(_rnd, _SparkKind.glow),
    for (var i = 0; i < 14; i++) _Spark(_rnd, _SparkKind.streak),
  ];

  Color _color(int tone) => switch (tone) {
        0 => accent,
        1 => Color.lerp(accent, Colors.white, 0.45)!,
        2 => Colors.white,
        _ => const Color(0xFFFDE68A),
      };

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final paint = Paint();
    final glowPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    for (final s in _sparks) {
      final local = ((t - s.delay) / (1 - s.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final travel = Curves.easeOutExpo.transform(local);
      final fade = local < 0.15
          ? local / 0.15
          : 1 - Curves.easeIn.transform((local - 0.15) / 0.85);
      final dir = Offset(math.cos(s.angle), math.sin(s.angle));
      // Gentle upward float instead of falling.
      final pos = dir * s.distance * travel + Offset(0, -18 * local);
      final color = _color(s.tone);

      switch (s.kind) {
        case _SparkKind.star:
          final twinkle = 0.55 + 0.45 * math.sin(local * 14 + s.phase);
          final r = s.size * twinkle * (1 - local * 0.4);
          paint.color = color.withValues(alpha: fade);
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(s.spin * local);
          canvas.drawPath(_star(r), paint);
          canvas.restore();
        case _SparkKind.glow:
          glowPaint.color = color.withValues(alpha: fade * 0.9);
          canvas.drawCircle(pos, s.size * (1 - local * 0.5), glowPaint);
        case _SparkKind.streak:
          // Short trail behind the head, shrinking as it slows down.
          final len = s.size * (1 - travel) + 2;
          final tail = pos - dir * len;
          paint
            ..shader = LinearGradient(
              colors: [
                color.withValues(alpha: 0),
                color.withValues(alpha: fade)
              ],
            ).createShader(Rect.fromPoints(tail, pos))
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(tail, pos, paint);
          paint.shader = null;
      }
    }
  }

  /// 4-point sparkle (concave diamond).
  static Path _star(double r) {
    final k = r * 0.22;
    return Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(k, -k, r, 0)
      ..quadraticBezierTo(k, k, 0, r)
      ..quadraticBezierTo(-k, k, -r, 0)
      ..quadraticBezierTo(-k, -k, 0, -r)
      ..close();
  }

  @override
  bool shouldRepaint(_SparkleBurstPainter old) =>
      old.t != t || old.accent != accent;
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 9) {
      canvas.drawLine(
          Offset(x, 0), Offset(math.min(x + 5, size.width), 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Rounded card with two half-circle notches at [notchY] — boarding-pass look.
class _TicketClipper extends CustomClipper<Path> {
  const _TicketClipper({required this.notchY, required this.notchRadius});

  final double notchY;
  final double notchRadius;

  @override
  Path getClip(Size size) {
    final card = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(24)));
    if (notchY <= 0) return card; // not measured yet
    final y = notchY;
    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: notchRadius))
      ..addOval(
          Rect.fromCircle(center: Offset(size.width, y), radius: notchRadius));
    return Path.combine(PathOperation.difference, card, notches);
  }

  @override
  bool shouldReclip(_TicketClipper old) =>
      old.notchY != notchY || old.notchRadius != notchRadius;
}
