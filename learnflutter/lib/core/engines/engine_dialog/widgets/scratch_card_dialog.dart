import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

/// Dialog thẻ cào:
/// - Lớp phủ bạc ánh kim; kéo ngón tay để cào, vụn bạc rơi theo trọng lực.
/// - Cào đủ [revealThreshold] (mặc định 60%) → tự lộ toàn bộ, lấp lánh + chime.
/// - Phần thưởng là widget bất kỳ ([prize]) — mặc định hiển thị [prizeText].
class AppScratchCardDialog extends StatefulWidget {
  const AppScratchCardDialog({
    super.key,
    this.title = 'Cào để nhận quà',
    this.prizeText = 'Bạn nhận được 20.000 ₫',
    this.prize,
    this.revealThreshold = 0.6,
    this.brushRadius = 22,
    this.claimText = 'Nhận quà',
    this.onRevealed,
    this.accentColor = const Color(0xFFF59E0B),
    this.playSound = true,
    this.haptics = true,
  });

  final String title;
  final String prizeText;

  /// Nội dung dưới lớp cào — null → icon quà + [prizeText].
  final Widget? prize;

  /// Tỷ lệ diện tích cào để tự lộ (0..1).
  final double revealThreshold;
  final double brushRadius;
  final String claimText;
  final VoidCallback? onRevealed;
  final Color accentColor;
  final bool playSound;
  final bool haptics;

  @override
  State<AppScratchCardDialog> createState() => _AppScratchCardDialogState();
}

class _Flake {
  _Flake(this.pos, this.vel, this.size, this.spin);

  Offset pos;
  Offset vel;
  final double size;
  final double spin;
  double age = 0;
}

class _AppScratchCardDialogState extends State<AppScratchCardDialog>
    with TickerProviderStateMixin {
  static const _cols = 24, _rows = 14;

  final _strokes = <List<Offset>>[];
  final _cells = <int>{};
  final _flakes = <_Flake>[];
  final _rnd = math.Random();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  DateTime _lastHaptic = DateTime.fromMillisecondsSinceEpoch(0);
  bool _revealed = false;

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final AnimationController _sparkle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  double get _coverage => _cells.length / (_cols * _rows);

  @override
  void dispose() {
    _ticker.dispose();
    _fade.dispose();
    _sparkle.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt =
        _last == Duration.zero ? 0.016 : (now - _last).inMicroseconds / 1e6;
    _last = now;
    setState(() {
      for (final f in _flakes) {
        f.vel += Offset(0, 900 * dt);
        f.pos += f.vel * dt;
        f.age += dt;
      }
      _flakes.removeWhere((f) => f.age > 1.2);
    });
    if (_flakes.isEmpty) {
      _ticker.stop();
      _last = Duration.zero;
    }
  }

  void _scratch(Offset p, Size size, {bool start = false}) {
    if (_revealed) return;
    setState(() {
      if (start || _strokes.isEmpty) {
        _strokes.add([p]);
      } else {
        _strokes.last.add(p);
      }
      // Mark grid cells under the brush — interpolated along the segment so a fast
      // swipe (few, far-apart samples) counts everything it actually erased.
      final prev = _strokes.last.length > 1
          ? _strokes.last[_strokes.last.length - 2]
          : p;
      final steps =
          math.max(1, ((p - prev).distance / (widget.brushRadius / 2)).ceil());
      for (var k = 1; k <= steps; k++) {
        _markCells(Offset.lerp(prev, p, k / steps)!, size);
      }
      // Foil flakes.
      if (!MediaQuery.of(context).disableAnimations) {
        for (var i = 0; i < 2; i++) {
          _flakes.add(_Flake(
            p + Offset(_rnd.nextDouble() * 16 - 8, _rnd.nextDouble() * 16 - 8),
            Offset(_rnd.nextDouble() * 160 - 80, -_rnd.nextDouble() * 120),
            2 + _rnd.nextDouble() * 4,
            _rnd.nextDouble() * math.pi,
          ));
        }
      }
    });
    if (_flakes.isNotEmpty && !_ticker.isActive) _ticker.start();

    final now = DateTime.now();
    if (now.difference(_lastHaptic).inMilliseconds > 90) {
      _lastHaptic = now;
      DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    }
    if (_coverage >= widget.revealThreshold) _reveal();
  }

  void _markCells(Offset p, Size size) {
    final cw = size.width / _cols, ch = size.height / _rows;
    final r = widget.brushRadius;
    for (var cx = ((p.dx - r) / cw).floor();
        cx <= ((p.dx + r) / cw).floor();
        cx++) {
      for (var cy = ((p.dy - r) / ch).floor();
          cy <= ((p.dy + r) / ch).floor();
          cy++) {
        if (cx < 0 || cy < 0 || cx >= _cols || cy >= _rows) continue;
        final centre = Offset((cx + 0.5) * cw, (cy + 0.5) * ch);
        if ((centre - p).distance <= r) _cells.add(cy * _cols + cx);
      }
    }
  }

  void _reveal() {
    if (_revealed) return;
    setState(() => _revealed = true);
    DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
    DialogFeedback.play(DialogSound.reward, enabled: widget.playSound);
    if (MediaQuery.of(context).disableAnimations) {
      _fade.value = 1;
    } else {
      _fade.forward();
      _sparkle.forward();
    }
    widget.onRevealed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700, color: text)),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              _revealed
                  ? 'Chúc mừng bạn!'
                  : 'Dùng ngón tay cào lớp bạc • ${(_coverage * 100).round()}%',
              key: ValueKey(_revealed),
              style: TextStyle(fontSize: 13, color: muted),
            ),
          ),
          const SizedBox(height: 16),
          AspectRatio(
            aspectRatio: 1.7,
            child: LayoutBuilder(
              builder: (context, c) {
                final size = Size(c.maxWidth, c.maxHeight);
                return ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [
                      _prizeLayer(),
                      Semantics(
                        label: 'Lớp cào. Chạm hai lần để mở',
                        button: !_revealed,
                        onTap: _revealed ? null : _reveal,
                        child: GestureDetector(
                          onPanStart: (d) =>
                              _scratch(d.localPosition, size, start: true),
                          onPanUpdate: (d) => _scratch(d.localPosition, size),
                          child: AnimatedBuilder(
                            animation: _fade,
                            builder: (_, __) => Opacity(
                              opacity: 1 - _fade.value,
                              child: CustomPaint(
                                size: size,
                                painter: _FoilPainter(
                                  strokes: _strokes,
                                  radius: widget.brushRadius,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: CustomPaint(
                          size: size,
                          painter: _FlakesPainter(_flakes),
                        ),
                      ),
                      IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _sparkle,
                          builder: (_, __) => CustomPaint(
                            size: size,
                            painter: _TwinklePainter(
                                _sparkle.value, widget.accentColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _revealed ? () => Navigator.of(context).pop() : null,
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

  Widget _prizeLayer() =>
      widget.prize ??
      Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(widget.accentColor, Colors.white, 0.75)!,
              Color.lerp(widget.accentColor, Colors.white, 0.45)!,
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.card_giftcard_rounded,
                size: 48, color: widget.accentColor),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                widget.prizeText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF78350F),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Silver foil with a diagonal sheen and pattern; scratched strokes are erased.
class _FoilPainter extends CustomPainter {
  _FoilPainter({required this.strokes, required this.radius});

  final List<List<Offset>> strokes;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFCBD5E1),
            Color(0xFFF1F5F9),
            Color(0xFF94A3B8),
            Color(0xFFE2E8F0)
          ],
          stops: [0, 0.35, 0.7, 1],
        ).createShader(rect),
    );
    // Diamond pattern.
    final pattern = Paint()..color = Colors.white.withValues(alpha: 0.18);
    for (double y = -20; y < size.height + 20; y += 22) {
      for (double x = (y ~/ 22).isEven ? 0 : 11; x < size.width + 20; x += 22) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y - 5)
            ..lineTo(x + 5, y)
            ..lineTo(x, y + 5)
            ..lineTo(x - 5, y)
            ..close(),
          pattern,
        );
      }
    }
    final label = TextPainter(
      text: const TextSpan(
        text: 'CÀO TẠI ĐÂY',
        style: TextStyle(
          color: Color(0xFF64748B),
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 3,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(
        canvas, size.center(Offset(-label.width / 2, -label.height / 2)));

    // Erase scratched areas.
    final eraser = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(
            s.first, radius, Paint()..blendMode = BlendMode.clear);
        continue;
      }
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final p in s.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, eraser);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FoilPainter old) => true; // strokes mutate in place
}

class _FlakesPainter extends CustomPainter {
  _FlakesPainter(this.flakes);

  final List<_Flake> flakes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final f in flakes) {
      final a = (1 - f.age / 1.2).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(f.pos.dx, f.pos.dy);
      canvas.rotate(f.spin + f.age * 8);
      canvas.drawRect(
        Rect.fromCenter(
            center: Offset.zero, width: f.size, height: f.size * 0.6),
        Paint()..color = const Color(0xFFCBD5E1).withValues(alpha: a),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FlakesPainter old) => true;
}

/// Four-point twinkles popping over the revealed prize.
class _TwinklePainter extends CustomPainter {
  _TwinklePainter(this.t, this.color);

  final double t;
  final Color color;

  static final _rnd = math.Random(4);
  static final _stars = List.generate(
    14,
    (_) => (
      x: _rnd.nextDouble(),
      y: _rnd.nextDouble(),
      d: _rnd.nextDouble() * 0.5
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    for (final s in _stars) {
      final local = ((t - s.d) / 0.5).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;
      final r = 10 * math.sin(local * math.pi);
      final c = Offset(s.x * size.width, s.y * size.height);
      final k = r * 0.22;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + r, c.dy)
          ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - r),
        Paint()..color = (s.d > 0.25 ? Colors.white : color),
      );
    }
  }

  @override
  bool shouldRepaint(_TwinklePainter old) => old.t != t;
}
