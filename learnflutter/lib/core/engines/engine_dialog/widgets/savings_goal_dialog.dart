import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

/// Dialog mục tiêu tiết kiệm:
/// - Hũ tròn chứa "nước" có sóng chạy, mực nước = % đã tiết kiệm (dâng lên khi mở / khi nạp).
/// - Chip nạp nhanh → đồng xu rơi vào hũ, mực nước dâng, số tiền đếm lên.
/// - Huy hiệu mốc 25/50/75/100% sáng lên khi vượt mốc; đạt 100% → ăn mừng.
///
/// Trả về tổng số tiền đã nạp trong lần mở này, hoặc `null` nếu không nạp.
class AppSavingsGoalDialog extends StatefulWidget {
  const AppSavingsGoalDialog({
    super.key,
    required this.goalName,
    required this.target,
    required this.saved,
    this.icon = Icons.beach_access_rounded,
    this.currency = '₫',
    this.quickDeposits = const [50000, 100000, 200000, 500000],
    this.onDeposit,
    this.accentColor = const Color(0xFF0EA5E9),
    this.playSound = true,
    this.haptics = true,
  });

  final String goalName;
  final int target;
  final int saved;
  final IconData icon;
  final String currency;
  final List<int> quickDeposits;

  /// Chuyển tiền vào mục tiêu — `true` thành công. Null → chỉ cập nhật UI.
  final Future<bool> Function(int amount)? onDeposit;
  final Color accentColor;
  final bool playSound;
  final bool haptics;

  @override
  State<AppSavingsGoalDialog> createState() => _AppSavingsGoalDialogState();
}

class _AppSavingsGoalDialogState extends State<AppSavingsGoalDialog>
    with TickerProviderStateMixin {
  static const _milestones = [0.25, 0.5, 0.75, 1.0];

  late int _saved = widget.saved;
  int _deposited = 0;
  bool _busy = false;

  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  /// Level animation from the previous fill to the new one.
  late final AnimationController _level = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  double _fromFill = 0;

  late final AnimationController _coin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  late final AnimationController _party = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  double get _fill =>
      widget.target <= 0 ? 0 : (_saved / widget.target).clamp(0.0, 1.0);

  double get _shownFill {
    final t = Curves.easeOutCubic.transform(_level.value);
    return _fromFill + (_fill - _fromFill) * t;
  }

  @override
  void initState() {
    super.initState();
    _level.forward(); // rise from empty on open
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _wave.stop();
      _level.value = 1;
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    _level.dispose();
    _coin.dispose();
    _party.dispose();
    super.dispose();
  }

  Future<void> _deposit(int amount) async {
    if (_busy || _fill >= 1) return;
    setState(() => _busy = true);
    var ok = true;
    if (widget.onDeposit != null) {
      try {
        ok = await widget.onDeposit!(amount);
      } catch (_) {
        ok = false;
      }
    }
    if (!mounted) return;
    if (!ok) {
      setState(() => _busy = false);
      DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Nạp tiền thất bại, vui lòng thử lại')),
      );
      return;
    }

    final reduce = MediaQuery.of(context).disableAnimations;
    if (!reduce) await _coin.forward(from: 0);
    if (!mounted) return;
    final before = _fill;
    setState(() {
      _fromFill = _shownFill;
      _saved += amount;
      _deposited += amount;
      _busy = false;
    });
    reduce ? _level.value = 1 : _level.forward(from: 0);

    final crossed = _milestones.where((m) => before < m && _fill >= m).toList();
    if (_fill >= 1 && before < 1) {
      DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
      DialogFeedback.play(DialogSound.reward, enabled: widget.playSound);
      if (!reduce) _party.forward(from: 0);
    } else if (crossed.isNotEmpty) {
      DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
    } else {
      DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final done = _fill >= 1;

    return DialogSurface(
      onClose: () =>
          Navigator.of(context).pop(_deposited > 0 ? _deposited : null),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, color: widget.accentColor),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.goalName,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 180,
            height: 200,
            child: AnimatedBuilder(
              animation: Listenable.merge([_wave, _level, _coin, _party]),
              builder: (_, __) => Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  Positioned(
                    bottom: 0,
                    child: CustomPaint(
                      size: const Size.square(180),
                      painter: _JarPainter(
                        fill: _shownFill,
                        wave: _wave.value,
                        color:
                            done ? const Color(0xFF16A34A) : widget.accentColor,
                        track: muted.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 70,
                    child: Text(
                      '${(_shownFill * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 8, color: Colors.black26)],
                      ),
                    ),
                  ),
                  if (_coin.isAnimating) _fallingCoin(),
                  if (_party.isAnimating)
                    Positioned(
                      bottom: 100,
                      child: CustomPaint(
                        size: Size.zero,
                        painter: _BurstPainter(_party.value),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            tween: Tween(end: _saved.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatDialogAmount(v),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: text,
                    ),
                  ),
                  TextSpan(
                    text:
                        ' / ${formatDialogAmount(widget.target)} ${widget.currency}',
                    style: TextStyle(fontSize: 14, color: muted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [for (final m in _milestones) _badge(m, muted)],
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: done
                ? Text(
                    'Hoàn thành mục tiêu! 🎉',
                    key: const ValueKey('done'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF16A34A),
                    ),
                  )
                : Wrap(
                    key: const ValueKey('chips'),
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final q in widget.quickDeposits)
                        ActionChip(
                          avatar: Icon(Icons.add_rounded,
                              size: 16, color: widget.accentColor),
                          label: Text(formatDialogAmount(q)),
                          onPressed: _busy ? null : () => _deposit(q),
                          side: BorderSide(
                            color: widget.accentColor.withValues(alpha: 0.4),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(_deposited > 0 ? _deposited : null),
            style: FilledButton.styleFrom(
              backgroundColor:
                  done ? const Color(0xFF16A34A) : widget.accentColor,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Xong',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _fallingCoin() {
    // Drops from the top, slight bounce at the surface, fades as it sinks in.
    final t = _coin.value;
    final y = Curves.easeIn.transform(math.min(1, t / 0.75));
    final surface = 200 - 180 * _shownFill.clamp(0.08, 0.95) - 20;
    final bounce = t > 0.75 ? math.sin((t - 0.75) / 0.25 * math.pi) * 10 : 0.0;
    return Positioned(
      top: -10 + (surface + 10) * y - bounce,
      child: Opacity(
        opacity: (t > 0.85 ? 1 - (t - 0.85) / 0.15 : 1.0).clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()..rotateY(t * math.pi * 4),
          child: Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFFFDE68A), Color(0xFFD97706)],
              ),
            ),
            child: const Center(
              child: Text(
                '₫',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF92400E),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(double m, Color muted) {
    final reached = _fill >= m;
    final color =
        reached ? const Color(0xFFF59E0B) : muted.withValues(alpha: 0.35);
    Widget badge = Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: reached ? 0.18 : 0.08),
            border: Border.all(color: color, width: 2),
          ),
          child: Icon(
            m == 1 ? Icons.emoji_events_rounded : Icons.military_tech_rounded,
            size: 20,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${(m * 100).round()}%',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: reached ? const Color(0xFFF59E0B) : muted,
          ),
        ),
      ],
    );
    if (reached) {
      badge = badge.animate(key: ValueKey('m$m-$reached')).scaleXY(
          begin: 0.6, end: 1, duration: 400.ms, curve: Curves.easeOutBack);
    }
    return Semantics(
      label: 'Mốc ${(m * 100).round()}%${reached ? ', đã đạt' : ''}',
      excludeSemantics: true,
      child: badge,
    );
  }
}

/// Round jar with a two-layer animated sine-wave liquid at [fill].
class _JarPainter extends CustomPainter {
  _JarPainter({
    required this.fill,
    required this.wave,
    required this.color,
    required this.track,
  });

  final double fill, wave;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, size.height - r);
    final circle = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    canvas.drawPath(circle, Paint()..color = track);

    canvas.save();
    canvas.clipPath(circle);
    final top = c.dy + r - fill * 2 * r;
    final amp = fill <= 0 || fill >= 1 ? 0.0 : 6.0;
    for (final (phase, alpha) in [(0.0, 0.55), (math.pi, 1.0)]) {
      final path = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width; x += 4) {
        final y = top +
            math.sin(
                    x / size.width * math.pi * 2 + wave * math.pi * 2 + phase) *
                amp;
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(color, Colors.white, 0.25)!.withValues(alpha: alpha),
              color.withValues(alpha: alpha),
            ],
          ).createShader(Rect.fromLTWH(0, top, size.width, size.height - top)),
      );
    }
    canvas.restore();

    // Glass rim + highlight.
    canvas.drawCircle(
      c,
      r - 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color.withValues(alpha: 0.35),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r - 14),
      math.pi * 1.1,
      math.pi * 0.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_JarPainter old) =>
      old.fill != fill || old.wave != wave || old.color != color;
}

/// Goal-reached celebration: gold and accent sparks bursting outward.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t);

  final double t;

  static final _rnd = math.Random(9);
  static final _sparks = List.generate(
    28,
    (_) => (
      angle: _rnd.nextDouble() * math.pi * 2,
      dist: 70 + _rnd.nextDouble() * 70,
      size: 3 + _rnd.nextDouble() * 4,
      color: [
        const Color(0xFFF59E0B),
        const Color(0xFF16A34A),
        const Color(0xFF0EA5E9),
        const Color(0xFFEC4899),
      ][_rnd.nextInt(4)],
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final e = Curves.easeOutExpo.transform(t);
    for (final s in _sparks) {
      final pos = Offset(math.cos(s.angle), math.sin(s.angle)) * s.dist * e;
      canvas.drawCircle(
        pos,
        s.size * (1 - t * 0.5),
        Paint()
          ..color = s.color.withValues(alpha: 1 - Curves.easeIn.transform(t)),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}
