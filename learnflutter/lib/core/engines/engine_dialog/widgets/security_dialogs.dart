import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

enum AppSessionAction { stay, logout, expired }

/// Dialog cảnh báo phiên sắp hết hạn:
/// - Vòng đếm ngược lớn, đổi màu xanh → cam → đỏ; 10 giây cuối vòng đập nhịp,
///   5 giây cuối rung mỗi giây.
/// - Hết giờ → tự đóng với [AppSessionAction.expired].
/// - "Tiếp tục" gọi [onStay] (vd refresh token) — lỗi thì báo và giữ dialog.
class AppSessionTimeoutDialog extends StatefulWidget {
  const AppSessionTimeoutDialog({
    super.key,
    this.countdown = const Duration(seconds: 60),
    this.title = 'Phiên sắp hết hạn',
    this.message =
        'Vì lý do bảo mật, bạn sẽ được đăng xuất nếu không có thao tác nào.',
    this.onStay,
    this.stayText = 'Tiếp tục phiên',
    this.logoutText = 'Đăng xuất',
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  });

  final Duration countdown;
  final String title;
  final String message;

  /// Gia hạn phiên — `true` thành công. Null → đóng ngay với `stay`.
  final Future<bool> Function()? onStay;
  final String stayText;
  final String logoutText;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppSessionTimeoutDialog> createState() =>
      _AppSessionTimeoutDialogState();
}

class _AppSessionTimeoutDialogState extends State<AppSessionTimeoutDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: widget.countdown,
  )
    ..addListener(_onTick)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish(AppSessionAction.expired);
    });
  int _lastSecond = -1;
  bool _staying = false;
  String? _error;
  bool _closed = false;

  int get _secondsLeft =>
      ((1 - _ring.value) * widget.countdown.inMilliseconds / 1000).ceil();

  @override
  void initState() {
    super.initState();
    _ring.forward();
  }

  void _onTick() {
    final s = _secondsLeft;
    if (s != _lastSecond) {
      _lastSecond = s;
      if (s <= 5 && s > 0) {
        DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
      }
    }
    setState(() {});
  }

  void _finish(AppSessionAction action) {
    if (_closed || !mounted) return;
    _closed = true;
    _ring.stop();
    Navigator.of(context).pop(action);
  }

  Future<void> _stay() async {
    if (widget.onStay == null) return _finish(AppSessionAction.stay);
    setState(() {
      _staying = true;
      _error = null;
    });
    _ring.stop(); // don't expire while refreshing
    bool ok;
    try {
      ok = await widget.onStay!();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (ok) {
      DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
      return _finish(AppSessionAction.stay);
    }
    setState(() {
      _staying = false;
      _error = 'Không gia hạn được phiên. Vui lòng thử lại.';
    });
    _ring.forward();
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final left = 1 - _ring.value;
    final color = left > 0.5
        ? Color.lerp(
            const Color(0xFFF59E0B), widget.accentColor, (left - 0.5) * 2)!
        : Color.lerp(
            const Color(0xFFDC2626), const Color(0xFFF59E0B), left * 2)!;
    final s = _secondsLeft;
    // Last 10s: ring "beats" once per second.
    final frac = (1 - _ring.value) * widget.countdown.inMilliseconds / 1000 % 1;
    final beat = s <= 10 ? 1 + 0.06 * math.sin(frac * math.pi) : 1.0;

    return DialogSurface(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.scale(
            scale: beat,
            child: SizedBox.square(
              dimension: 132,
              child: CustomPaint(
                painter: _CountdownRingPainter(
                  progress: left,
                  color: color,
                  track: muted.withValues(alpha: 0.15),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$s',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          color: color,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text('giây',
                          style: TextStyle(fontSize: 12, color: muted)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            widget.title,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w700, color: text),
          ),
          const SizedBox(height: 6),
          Text(
            _error ?? widget.message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: _error != null ? const Color(0xFFDC2626) : muted,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      _staying ? null : () => _finish(AppSessionAction.logout),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(widget.logoutText),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _staying ? null : _stay,
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _staying
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.stayText,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  _CountdownRingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final rect = const Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_CountdownRingPainter old) =>
      old.progress != progress || old.color != color;
}

/// Dialog cảnh báo đăng nhập lạ:
/// - Khiên với sóng radar lan toả, thông tin thiết bị / vị trí / thời gian / IP.
/// - "Đây là tôi" (đóng, trả `true`) và "Không phải tôi" — phải **giữ 1 giây**
///   để xác nhận (tránh bấm nhầm hành động khoá tài khoản), trả `false`.
class AppSecurityAlertDialog extends StatefulWidget {
  const AppSecurityAlertDialog({
    super.key,
    required this.device,
    this.location,
    this.time,
    this.ip,
    this.title = 'Phát hiện đăng nhập lạ',
    this.message =
        'Tài khoản của bạn vừa được đăng nhập trên một thiết bị mới. Nếu không phải bạn, hãy khoá tài khoản ngay.',
    this.confirmText = 'Đây là tôi',
    this.denyText = 'Không phải tôi — Khoá tài khoản',
    this.holdDuration = const Duration(milliseconds: 1000),
    this.haptics = true,
  });

  final String device;
  final String? location;
  final DateTime? time;
  final String? ip;
  final String title;
  final String message;
  final String confirmText;
  final String denyText;
  final Duration holdDuration;
  final bool haptics;

  @override
  State<AppSecurityAlertDialog> createState() => _AppSecurityAlertDialogState();
}

class _AppSecurityAlertDialogState extends State<AppSecurityAlertDialog>
    with SingleTickerProviderStateMixin {
  static const _danger = Color(0xFFDC2626);

  late final AnimationController _radar = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  @override
  void initState() {
    super.initState();
    DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.of(context).disableAnimations && !_radar.isAnimating) {
      _radar.repeat();
    }
  }

  @override
  void dispose() {
    _radar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final t = widget.time;

    return DialogSurface(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 110,
            child: AnimatedBuilder(
              animation: _radar,
              builder: (_, __) => CustomPaint(
                painter: _RadarPainter(_radar.value, _danger),
                child: const Center(
                  child:
                      Icon(Icons.gpp_maybe_rounded, size: 46, color: _danger),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.title,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w700, color: text),
          ),
          const SizedBox(height: 6),
          Text(
            widget.message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: muted, height: 1.4),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: muted.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _info(Icons.smartphone_rounded, widget.device, text, muted),
                if (widget.location != null)
                  _info(Icons.place_outlined, widget.location!, text, muted),
                if (t != null)
                  _info(
                    Icons.schedule_rounded,
                    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} • ${t.day.toString().padLeft(2, '0')}/${t.month.toString().padLeft(2, '0')}/${t.year}',
                    text,
                    muted,
                  ),
                if (widget.ip != null)
                  _info(Icons.lan_outlined, 'IP ${widget.ip}', text, muted),
              ]
                  .animate(interval: 60.ms)
                  .fadeIn(duration: 250.ms)
                  .slideX(begin: 0.1),
            ),
          ),
          const SizedBox(height: 20),
          HoldToConfirmButton(
            label: widget.denyText,
            color: _danger,
            duration: widget.holdDuration,
            haptics: widget.haptics,
            onConfirmed: () => Navigator.of(context).pop(false),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(widget.confirmText),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String value, Color text, Color muted) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: muted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                    fontSize: 13, color: text, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.width / 2;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(
        c,
        maxR * (0.35 + 0.65 * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.45 * (1 - p)),
      );
    }
    canvas.drawCircle(
        c, maxR * 0.42, Paint()..color = color.withValues(alpha: 0.1));
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t;
}

/// Nút phải **nhấn giữ** đủ [duration] mới kích hoạt — dùng cho hành động nguy hiểm.
/// Nền tô dần theo thời gian giữ; thả sớm → lùi về.
class HoldToConfirmButton extends StatefulWidget {
  const HoldToConfirmButton({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.color = const Color(0xFFDC2626),
    this.duration = const Duration(milliseconds: 1000),
    this.haptics = true,
  });

  final String label;
  final VoidCallback onConfirmed;
  final Color color;
  final Duration duration;
  final bool haptics;

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
        widget.onConfirmed();
      }
    });

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  void _start() {
    DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
    _hold.forward();
  }

  void _cancel() {
    if (_hold.isCompleted) return;
    _hold.animateBack(0, duration: const Duration(milliseconds: 250));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.label}. Nhấn giữ để xác nhận',
      // Screen readers can't time a hold — a double-tap confirms directly.
      onTap: widget.onConfirmed,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _start(),
        onTapUp: (_) => _cancel(),
        onTapCancel: _cancel,
        child: AnimatedBuilder(
          animation: _hold,
          builder: (_, __) => Container(
            height: 50,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: widget.color.withValues(alpha: 0.5)),
            ),
            child: Stack(
              children: [
                FractionallySizedBox(
                  widthFactor: _hold.value,
                  heightFactor: 1,
                  child: ColoredBox(color: widget.color),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: 18,
                          color: Color.lerp(
                              widget.color, Colors.white, _hold.value),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _hold.value > 0 ? 'Giữ để xác nhận…' : widget.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color.lerp(
                                  widget.color, Colors.white, _hold.value),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
