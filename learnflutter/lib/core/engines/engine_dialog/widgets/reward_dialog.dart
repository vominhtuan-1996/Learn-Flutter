import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

/// Dialog phần thưởng / hoàn tiền:
/// - Hộp quà lắc nhẹ chờ chạm, tia sáng xoay phía sau.
/// - Chạm → nắp bật lên xoay 3D, đồng xu xoay bung ra rơi theo trọng lực, chime + rung.
/// - Số tiền thưởng đếm tăng, nút "Nhận ngay".
class AppRewardDialog extends StatefulWidget {
  const AppRewardDialog({
    super.key,
    required this.amount,
    this.currency = '₫',
    this.title = 'Chúc mừng!',
    this.subtitle = 'Bạn nhận được hoàn tiền',
    this.hintText = 'Chạm vào hộp quà để mở',
    this.claimText = 'Nhận ngay',
    this.autoOpen = false,
    this.accentColor = const Color(0xFFF59E0B),
    this.onClaim,
    this.playSound = true,
    this.haptics = true,
  });

  final num amount;
  final String currency;
  final String title;
  final String subtitle;
  final String hintText;
  final String claimText;

  /// Mở hộp ngay khi dialog hiện (không chờ chạm).
  final bool autoOpen;
  final Color accentColor;
  final VoidCallback? onClaim;
  final bool playSound;
  final bool haptics;

  @override
  State<AppRewardDialog> createState() => _AppRewardDialogState();
}

class _AppRewardDialogState extends State<AppRewardDialog>
    with TickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();
  late final AnimationController _rays = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  bool get _opened => _open.status != AnimationStatus.dismissed;

  @override
  void initState() {
    super.initState();
    if (widget.autoOpen) {
      Future.delayed(const Duration(milliseconds: 500), _openBox);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _idle.stop();
      _rays.stop();
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    _rays.dispose();
    _open.dispose();
    super.dispose();
  }

  void _openBox() {
    if (!mounted || _opened) return;
    setState(() {});
    _idle.stop();
    DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
    DialogFeedback.play(DialogSound.reward, enabled: widget.playSound);
    if (MediaQuery.of(context).disableAnimations) {
      _open.value = 1;
    } else {
      _open.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final gold = widget.accentColor;

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 200,
            child: Semantics(
              label: 'Mở quà',
              button: !_opened,
              onTap: _opened ? null : _openBox,
              child: GestureDetector(
                onTap: _openBox,
                behavior: HitTestBehavior.opaque,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_idle, _rays, _open]),
                  builder: (context, _) => Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(260, 260),
                        painter: _RaysPainter(
                          rotation: _rays.value * math.pi * 2,
                          color: gold,
                          strength: 0.35 + 0.65 * _iv(_open.value, 0.1, 0.4),
                        ),
                      ),
                      _buildGift(gold),
                      CustomPaint(
                        size: Size.zero,
                        painter: _CoinBurstPainter(_iv(_open.value, 0.15, 1)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: ScaleTransition(
                scale: Tween(begin: 0.8, end: 1.0).animate(
                  CurvedAnimation(parent: a, curve: Curves.easeOutBack),
                ),
                child: c,
              ),
            ),
            child:
                _opened ? _buildReward(text, muted, gold) : _buildHint(muted),
          ),
        ],
      ),
    );
  }

  Widget _buildGift(Color gold) {
    // Idle: wiggle bursts with a pause between (sin over the first 40% of the loop).
    final i = _idle.value;
    final wiggle = i < 0.4 ? math.sin(i / 0.4 * math.pi * 4) * 0.08 : 0.0;
    final o = _open.value;
    final lidT = Curves.easeOutCubic.transform(_iv(o, 0.0, 0.45));
    final boxFade = 1 - _iv(o, 0.35, 0.6);
    final squash = math.sin(math.pi * _iv(o, 0.0, 0.15)) * 0.12;
    const ribbon = Color(0xFFDC2626);

    return Transform.rotate(
      angle: wiggle,
      child: Opacity(
        opacity: boxFade,
        child: SizedBox(
          width: 120,
          height: 120,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Box body
              Transform.scale(
                scaleX: 1 + squash,
                scaleY: 1 - squash,
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: 100,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color.lerp(gold, Colors.white, 0.2)!, gold],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: gold.withValues(alpha: 0.45),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(width: 18, color: ribbon),
                  ),
                ),
              ),
              // Lid flies up and tumbles in 3D.
              Positioned(
                bottom: 72,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.002)
                    ..translateByDouble(30 * lidT, -110 * lidT, 0, 1)
                    ..rotateZ(0.9 * lidT)
                    ..rotateX(-1.2 * lidT),
                  child: SizedBox(
                    width: 112,
                    height: 44,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        Container(
                          height: 26,
                          decoration: BoxDecoration(
                            color: Color.lerp(gold, Colors.white, 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Container(width: 18, color: ribbon),
                          ),
                        ),
                        // Bow
                        Positioned(
                          top: 0,
                          child: Row(
                            children: [
                              _bowLoop(ribbon, -0.5),
                              const SizedBox(width: 4),
                              _bowLoop(ribbon, 0.5),
                            ],
                          ),
                        ),
                      ],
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

  Widget _bowLoop(Color c, double angle) => Transform.rotate(
        angle: angle,
        child: Container(
          width: 22,
          height: 16,
          decoration: BoxDecoration(
            border: Border.all(color: c, width: 5),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

  Widget _buildHint(Color muted) => Padding(
        key: const ValueKey('hint'),
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: Text(
          widget.hintText,
          style: TextStyle(fontSize: 14, color: muted),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .fade(begin: 0.45, end: 1, duration: 900.ms),
      );

  Widget _buildReward(Color text, Color muted, Color gold) => Column(
        key: const ValueKey('reward'),
        children: [
          Text(
            widget.title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: text,
            ),
          ),
          const SizedBox(height: 4),
          Text(widget.subtitle, style: TextStyle(fontSize: 14, color: muted)),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: widget.amount.toDouble()),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => ShaderMask(
              shaderCallback: (r) => LinearGradient(
                colors: [Color.lerp(gold, Colors.white, 0.3)!, gold],
              ).createShader(r),
              child: Text(
                '+${formatDialogAmount(v)} ${widget.currency}',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onClaim?.call();
            },
            style: FilledButton.styleFrom(
              backgroundColor: gold,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              widget.claimText,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
}

double _iv(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

/// Soft rotating light rays (sunburst) behind the gift.
class _RaysPainter extends CustomPainter {
  _RaysPainter({
    required this.rotation,
    required this.color,
    required this.strength,
  });

  final double rotation, strength;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    const rays = 12;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.45 * strength),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    for (var i = 0; i < rays; i++) {
      final a = rotation + i * math.pi * 2 / rays;
      const half = math.pi / rays / 2;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + math.cos(a - half) * r, c.dy + math.sin(a - half) * r)
          ..lineTo(c.dx + math.cos(a + half) * r, c.dy + math.sin(a + half) * r)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) =>
      old.rotation != rotation || old.strength != strength;
}

class _Coin {
  _Coin(math.Random rnd)
      : angle = -math.pi / 2 + (rnd.nextDouble() - 0.5) * 2.2,
        speed = 280 + rnd.nextDouble() * 260,
        spin = 6 + rnd.nextDouble() * 10,
        size = 14 + rnd.nextDouble() * 10,
        delay = rnd.nextDouble() * 0.15;

  final double angle, speed, spin, size, delay;
}

/// Gold coins burst upward, spin on their axis (3D squash) and fall.
class _CoinBurstPainter extends CustomPainter {
  _CoinBurstPainter(this.t);

  final double t;

  // ponytail: fixed seed — same burst every time, no per-frame allocation.
  static final _rnd = math.Random(3);
  static final _coins = List.generate(18, (_) => _Coin(_rnd));
  static const _gravity = 1100.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    for (final coin in _coins) {
      final local = ((t - coin.delay) / (1 - coin.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final time = local * 1.3;
      final pos = Offset(
        math.cos(coin.angle) * coin.speed * time,
        math.sin(coin.angle) * coin.speed * time + 0.5 * _gravity * time * time,
      );
      final fade = 1 - Curves.easeIn.transform(local);
      final squash = math.cos(coin.spin * time).abs().clamp(0.12, 1.0);
      final rect = Rect.fromCenter(
        center: pos,
        width: coin.size * squash,
        height: coin.size,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0xFFFDE68A).withValues(alpha: fade),
              const Color(0xFFD97706).withValues(alpha: fade),
            ],
          ).createShader(rect),
      );
      canvas.drawOval(
        rect.deflate(coin.size * 0.15 * squash),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFB45309).withValues(alpha: fade * 0.6),
      );
    }
  }

  @override
  bool shouldRepaint(_CoinBurstPainter old) => old.t != t;
}
