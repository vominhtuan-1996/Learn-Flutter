import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

class AppWheelSegment {
  const AppWheelSegment(this.label, {required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;
}

/// Index of the segment under the top pointer for wheel rotation [angle]
/// (radians, clockwise). Segment 0 starts at 12 o'clock and runs clockwise.
int wheelIndexAt(double angle, int count) {
  final seg = math.pi * 2 / count;
  final local = (-angle) % (math.pi * 2); // wheel-local angle under the pointer
  return (local / seg).floor() % count;
}

/// Rotation to animate to so segment [index]'s centre stops under the pointer,
/// at least [spins] full turns past [current].
double wheelTargetAngle(double current, int index, int count, {int spins = 6}) {
  final seg = math.pi * 2 / count;
  final want = -(index + 0.5) * seg; // angle (mod 2π) that centres the segment
  final delta = (want - current) % (math.pi * 2);
  return current + spins * math.pi * 2 + delta;
}

/// Dialog vòng quay may mắn:
/// - Vòng quay giảm tốc tự nhiên; kim chỉ bật lên mỗi lần qua một ô, kèm rung.
/// - **Kết quả do [pickWinner] quyết định** (gọi server) — vòng quay chỉ diễn hoạt
///   tới ô đó, không tự random ở client trong sản phẩm thật.
/// - Ô trúng phát sáng, banner kết quả + lấp lánh.
///
/// Trả về index ô trúng khi bấm "Nhận thưởng", hoặc `null` khi đóng trước.
class AppLuckyWheelDialog extends StatefulWidget {
  const AppLuckyWheelDialog({
    super.key,
    required this.segments,
    this.pickWinner,
    this.title = 'Vòng quay may mắn',
    this.spinText = 'QUAY',
    this.claimText = 'Nhận thưởng',
    this.spinDuration = const Duration(milliseconds: 5200),
    this.accentColor = const Color(0xFFDC2626),
    this.playSound = true,
    this.haptics = true,
  }) : assert(segments.length >= 2);

  final List<AppWheelSegment> segments;

  /// Trả về index ô trúng (từ server). Null → random (chỉ dùng demo).
  final Future<int> Function()? pickWinner;
  final String title;
  final String spinText;
  final String claimText;
  final Duration spinDuration;
  final Color accentColor;
  final bool playSound;
  final bool haptics;

  @override
  State<AppLuckyWheelDialog> createState() => _AppLuckyWheelDialogState();
}

class _AppLuckyWheelDialogState extends State<AppLuckyWheelDialog>
    with TickerProviderStateMixin {
  double _angle = 0;
  int? _winner;
  bool _picking = false;
  String? _error;
  int _lastIndex = 0;
  DateTime _lastHaptic = DateTime.fromMillisecondsSinceEpoch(0);

  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: widget.spinDuration,
  );
  Animation<double> _spinAnim = const AlwaysStoppedAnimation(0);

  /// Pointer kick each time a segment boundary passes.
  late final AnimationController _kick = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool get _spinning => _spin.isAnimating || _picking;

  @override
  void initState() {
    super.initState();
    _spin.addListener(_onSpinTick);
  }

  @override
  void dispose() {
    _spin.dispose();
    _kick.dispose();
    _glow.dispose();
    super.dispose();
  }

  void _onSpinTick() {
    setState(() => _angle = _spinAnim.value);
    final idx = wheelIndexAt(_angle, widget.segments.length);
    if (idx != _lastIndex) {
      _lastIndex = idx;
      _kick.forward(from: 0);
      final now = DateTime.now();
      if (now.difference(_lastHaptic).inMilliseconds > 35) {
        _lastHaptic = now;
        DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
      }
    }
  }

  Future<void> _start() async {
    if (_spinning || _winner != null) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    int winner;
    try {
      winner = widget.pickWinner != null
          ? await widget.pickWinner!()
          : math.Random().nextInt(widget.segments.length);
    } catch (_) {
      if (mounted) {
        setState(() {
          _picking = false;
          _error = 'Không lấy được kết quả, vui lòng thử lại.';
        });
      }
      return;
    }
    if (!mounted) return;
    winner = winner.clamp(0, widget.segments.length - 1);
    setState(() => _picking = false);

    final target = wheelTargetAngle(_angle, winner, widget.segments.length);
    if (MediaQuery.of(context).disableAnimations) {
      setState(() => _angle = target);
    } else {
      _spinAnim = Tween(begin: _angle, end: target).animate(CurvedAnimation(
        parent: _spin,
        // Fast launch, long natural slowdown.
        curve: const Cubic(0.15, 0.75, 0.15, 1),
      ));
      await _spin.forward(from: 0);
    }
    if (!mounted) return;
    setState(() => _winner = winner);
    _glow.repeat(reverse: true);
    DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
    DialogFeedback.play(DialogSound.reward, enabled: widget.playSound);
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final win = _winner == null ? null : widget.segments[_winner!];

    return DialogSurface(
      onClose: _spinning ? null : () => Navigator.of(context).pop(_winner),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: text)),
          const SizedBox(height: 16),
          SizedBox.square(
            dimension: 280,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                AnimatedBuilder(
                  animation: _glow,
                  builder: (_, __) => CustomPaint(
                    size: const Size.square(270),
                    painter: _WheelPainter(
                      segments: widget.segments,
                      angle: _angle,
                      winner: _winner,
                      glow: _glow.value,
                      textColor: Colors.white,
                    ),
                  ),
                ),
                // Hub / spin button.
                Semantics(
                  button: true,
                  label: 'Quay',
                  excludeSemantics:
                      true, // child "QUAY" text would be read twice
                  onTap: _start,
                  child: GestureDetector(
                    onTap: _start,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color.lerp(widget.accentColor, Colors.white, 0.3)!,
                            widget.accentColor,
                          ],
                        ),
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: widget.accentColor.withValues(alpha: 0.5),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: _picking
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.spinText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                              ),
                            ),
                    ),
                  ),
                ),
                // Pointer at 12 o'clock, kicks on each boundary.
                Positioned(
                  top: -6,
                  child: AnimatedBuilder(
                    animation: _kick,
                    builder: (_, __) => Transform.rotate(
                      angle: -0.35 * math.sin(_kick.value * math.pi),
                      alignment: Alignment.topCenter,
                      child: CustomPaint(
                        size: const Size(30, 40),
                        painter: _PointerPainter(widget.accentColor),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (c, a) => ScaleTransition(
              scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
              child: FadeTransition(opacity: a, child: c),
            ),
            child: win == null
                ? Text(
                    _error ??
                        (_spinning ? 'Đang quay…' : 'Chạm QUAY để thử vận may'),
                    key: ValueKey('hint$_spinning$_error'),
                    style: TextStyle(
                      fontSize: 13,
                      color: _error != null ? const Color(0xFFDC2626) : muted,
                    ),
                  )
                : Container(
                    key: const ValueKey('win'),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: win.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border:
                          Border.all(color: win.color.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(win.icon ?? Icons.celebration_rounded,
                            color: win.color),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Bạn nhận được: ${win.label}',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, color: text),
                          ),
                        ),
                      ],
                    ),
                  ).animate().shimmer(duration: 1200.ms, delay: 200.ms),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed:
                win == null ? null : () => Navigator.of(context).pop(_winner),
            style: FilledButton.styleFrom(
              backgroundColor: widget.accentColor,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(widget.claimText,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({
    required this.segments,
    required this.angle,
    required this.winner,
    required this.glow,
    required this.textColor,
  });

  final List<AppWheelSegment> segments;
  final double angle;
  final int? winner;
  final double glow;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final seg = math.pi * 2 / segments.length;

    // Outer ring with bulbs.
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF1E293B));
    for (var i = 0; i < segments.length * 2; i++) {
      final a = i * seg / 2 - math.pi / 2;
      final lit = (i.isEven) == (glow > 0.5) || winner == null;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r - 7),
        3.2,
        Paint()
          ..color = lit ? const Color(0xFFFDE68A) : const Color(0xFF92400E),
      );
    }

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    final inner = r - 16;
    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      final start = -math.pi / 2 + i * seg;
      final isWin = i == winner;
      final color =
          isWin ? Color.lerp(s.color, Colors.white, 0.25 * glow)! : s.color;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: inner),
        start,
        seg,
        true,
        Paint()
          ..shader = RadialGradient(
            colors: [Color.lerp(color, Colors.white, 0.2)!, color],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: inner)),
      );
      // Divider.
      canvas.drawLine(
        Offset.zero,
        Offset(math.cos(start), math.sin(start)) * inner,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.5)
          ..strokeWidth = 1.5,
      );
      // Radial label.
      canvas.save();
      canvas.rotate(start + seg / 2);
      final tp = TextPainter(
        text: TextSpan(
          text: s.label,
          style: TextStyle(
            color: textColor,
            fontSize: segments.length > 8 ? 11 : 13,
            fontWeight: FontWeight.w800,
            shadows: const [Shadow(blurRadius: 3, color: Colors.black38)],
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: inner - 48);
      tp.paint(canvas, Offset(inner - 14 - tp.width, -tp.height / 2));
      canvas.restore();
    }
    if (winner != null) {
      // Winning slice outline pulses.
      final start = -math.pi / 2 + winner! * seg;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: inner - 2),
        start,
        seg,
        true,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 + 2 * glow
          ..color = Colors.white.withValues(alpha: 0.6 + 0.4 * glow),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.angle != angle || old.winner != winner || old.glow != glow;
}

class _PointerPainter extends CustomPainter {
  _PointerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, size.height * 0.25)
      ..quadraticBezierTo(
          size.width / 2, -size.height * 0.15, size.width, size.height * 0.25)
      ..close();
    canvas.drawShadow(path, Colors.black, 3, false);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawCircle(Offset(size.width / 2, size.height * 0.28), 4,
        Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.color != color;
}
