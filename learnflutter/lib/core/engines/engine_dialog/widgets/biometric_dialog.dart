import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

enum AppBiometricType { face, fingerprint }

enum AppBiometricResult { success, cancelled, fallback }

/// Dialog xác thực sinh trắc học (Face ID / vân tay):
/// - Glyph khuôn mặt có tia quét chạy lên xuống, hoặc vân tay sáng dần theo vòng.
/// - Thành công → glyph xanh + check tự vẽ; thất bại → đỏ + rung lắc, cho thử lại
///   hoặc chuyển sang PIN, hết [maxAttempts] chỉ còn PIN.
///
/// Dialog không gọi thẳng API sinh trắc — truyền [authenticate] (vd gọi `local_auth`)
/// để engine không phụ thuộc plugin native.
class AppBiometricDialog extends StatefulWidget {
  const AppBiometricDialog({
    super.key,
    required this.authenticate,
    this.type = AppBiometricType.face,
    this.title,
    this.subtitle = 'Xác thực để xác nhận giao dịch',
    this.fallbackText = 'Dùng mã PIN',
    this.retryText = 'Thử lại',
    this.maxAttempts = 3,
    this.accentColor = const Color(0xFF2563EB),
    this.playSound = true,
    this.haptics = true,
  });

  /// `true` = xác thực thành công. Exception được tính là thất bại.
  final Future<bool> Function() authenticate;
  final AppBiometricType type;

  /// Null → "Face ID" / "Vân tay" theo [type].
  final String? title;
  final String subtitle;
  final String fallbackText;
  final String retryText;
  final int maxAttempts;
  final Color accentColor;
  final bool playSound;
  final bool haptics;

  @override
  State<AppBiometricDialog> createState() => _AppBiometricDialogState();
}

enum _BioState { scanning, success, failed }

class _AppBiometricDialogState extends State<AppBiometricDialog>
    with TickerProviderStateMixin {
  static const _success = Color(0xFF16A34A);
  static const _error = Color(0xFFDC2626);

  late final AnimationController _scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _result = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  _BioState _state = _BioState.scanning;
  int _failures = 0;

  bool get _exhausted => _failures >= widget.maxAttempts;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    _scan.dispose();
    _result.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    if (!mounted) return;
    setState(() => _state = _BioState.scanning);
    _result.value = 0;
    if (!MediaQuery.of(context).disableAnimations) _scan.repeat();

    bool ok;
    try {
      ok = await widget.authenticate();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    _scan.stop();

    if (ok) {
      setState(() => _state = _BioState.success);
      DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
      DialogFeedback.play(DialogSound.success, enabled: widget.playSound);
      await _result.forward(from: 0);
      await Future.delayed(const Duration(milliseconds: 350));
      if (mounted) Navigator.of(context).pop(AppBiometricResult.success);
    } else {
      _failures++;
      setState(() => _state = _BioState.failed);
      DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
      _result.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final color = switch (_state) {
      _BioState.scanning => widget.accentColor,
      _BioState.success => _success,
      _BioState.failed => _error,
    };
    final title = widget.title ??
        (widget.type == AppBiometricType.face ? 'Face ID' : 'Vân tay');

    Widget glyph = SizedBox.square(
      dimension: 112,
      child: AnimatedBuilder(
        animation: Listenable.merge([_scan, _result]),
        builder: (_, __) => CustomPaint(
          painter: _BiometricGlyphPainter(
            type: widget.type,
            state: _state,
            color: color,
            scan: _scan.value,
            result: _result.value,
          ),
        ),
      ),
    );
    if (_state == _BioState.failed) {
      glyph = glyph.animate(key: ValueKey(_failures)).shakeX(hz: 5, amount: 7);
    }

    return DialogSurface(
      onClose: _state == _BioState.success
          ? null
          : () => Navigator.of(context).pop(AppBiometricResult.cancelled),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          glyph,
          const SizedBox(height: 18),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              switch (_state) {
                _BioState.scanning => widget.subtitle,
                _BioState.success => 'Xác thực thành công',
                _BioState.failed => _exhausted
                    ? 'Không nhận diện được. Vui lòng dùng mã PIN.'
                    : 'Không nhận diện được. Thử lại nhé.',
              },
              key: ValueKey((_state, _exhausted)),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: _state == _BioState.failed ? _error : muted,
              ),
            ),
          ),
          const SizedBox(height: 22),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: _state == _BioState.failed
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context)
                              .pop(AppBiometricResult.fallback),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(widget.fallbackText),
                        ),
                      ),
                      if (!_exhausted) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _run,
                            style: FilledButton.styleFrom(
                              backgroundColor: widget.accentColor,
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(widget.retryText),
                          ),
                        ),
                      ],
                    ],
                  )
                : TextButton(
                    onPressed: _state == _BioState.scanning
                        ? () => Navigator.of(context)
                            .pop(AppBiometricResult.fallback)
                        : null,
                    child: Text(widget.fallbackText),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BiometricGlyphPainter extends CustomPainter {
  _BiometricGlyphPainter({
    required this.type,
    required this.state,
    required this.color,
    required this.scan,
    required this.result,
  });

  final AppBiometricType type;
  final _BioState state;
  final Color color;
  final double scan, result;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.045
      ..strokeCap = StrokeCap.round
      ..color = color;

    if (state == _BioState.success) {
      _paintSuccess(canvas, size, stroke);
      return;
    }
    if (type == AppBiometricType.face) {
      _paintFace(canvas, size, stroke);
    } else {
      _paintFingerprint(canvas, size, stroke);
    }
  }

  void _paintFace(Canvas canvas, Size s, Paint p) {
    final w = s.width;
    // Corner brackets.
    final l = w * 0.24, r = w * 0.18;
    for (final (x, y, sx, sy) in [
      (0.0, 0.0, 1.0, 1.0),
      (w, 0.0, -1.0, 1.0),
      (0.0, w, 1.0, -1.0),
      (w, w, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y + sy * l)
          ..lineTo(x, y + sy * r)
          ..arcToPoint(Offset(x + sx * r, y),
              radius: Radius.circular(r), clockwise: sx * sy > 0)
          ..lineTo(x + sx * l, y),
        p,
      );
    }
    // Eyes, nose, smile.
    canvas.drawLine(Offset(w * 0.36, w * 0.38), Offset(w * 0.36, w * 0.45), p);
    canvas.drawLine(Offset(w * 0.64, w * 0.38), Offset(w * 0.64, w * 0.45), p);
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.5, w * 0.4)
        ..lineTo(w * 0.5, w * 0.56)
        ..lineTo(w * 0.45, w * 0.56),
      p,
    );
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(w * 0.5, w * 0.6), width: w * 0.32, height: w * 0.18),
      0.3,
      math.pi - 0.6,
      false,
      p,
    );

    if (state == _BioState.scanning && scan > 0) {
      // Glowing scan line sweeping down and up.
      final y = w * (0.12 + 0.76 * (0.5 - 0.5 * math.cos(scan * math.pi * 2)));
      final rect = Rect.fromLTWH(w * 0.1, y - 14, w * 0.8, 28);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0),
              color.withValues(alpha: 0.25),
              color.withValues(alpha: 0)
            ],
          ).createShader(rect),
      );
      canvas.drawLine(
        Offset(w * 0.12, y),
        Offset(w * 0.88, y),
        Paint()
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.9),
      );
    }
  }

  void _paintFingerprint(Canvas canvas, Size s, Paint p) {
    final c = Offset(s.width / 2, s.height * 0.55);
    const ridges = 6;
    for (var i = 0; i < ridges; i++) {
      final r = s.width * (0.08 + i * 0.075);
      // Ridges light up from the centre outward while scanning.
      final lit = state == _BioState.scanning
          ? ((scan * (ridges + 2)) - i).clamp(0.0, 1.0)
          : 1.0;
      final gap = 0.5 + (i % 3) * 0.25;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        math.pi + gap * 0.3,
        math.pi * 1.4 - gap * 0.4,
        false,
        p..color = color.withValues(alpha: 0.3 + 0.7 * lit),
      );
    }
  }

  void _paintSuccess(Canvas canvas, Size s, Paint p) {
    final c = s.center(Offset.zero);
    final r = s.width * 0.42;
    final t = Curves.easeOutCubic.transform(result);
    canvas.drawCircle(c, r, Paint()..color = color.withValues(alpha: 0.12 * t));
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2,
        math.pi * 2 * t, false, p);
    final markT = ((result - 0.4) / 0.6).clamp(0.0, 1.0);
    if (markT <= 0) return;
    final path = Path()
      ..moveTo(c.dx - r * 0.42, c.dy + r * 0.02)
      ..lineTo(c.dx - r * 0.1, c.dy + r * 0.34)
      ..lineTo(c.dx + r * 0.46, c.dy - r * 0.3);
    final m = path.computeMetrics().first;
    canvas.drawPath(
        m.extractPath(0, m.length * markT), p..strokeWidth = s.width * 0.06);
  }

  @override
  bool shouldRepaint(_BiometricGlyphPainter old) =>
      old.scan != scan ||
      old.result != result ||
      old.state != state ||
      old.color != color;
}
