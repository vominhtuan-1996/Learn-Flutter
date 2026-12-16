import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

/// Dialog đánh giá trải nghiệm sau giao dịch:
/// - Khuôn mặt biến hình mượt theo điểm (buồn đỏ → vui xanh, má hồng khi 5 sao).
/// - Sao chạm / kéo để chọn, mỗi sao nảy lên; tag gợi ý đổi theo điểm thấp / cao.
/// - Gửi xong: mặt nháy mắt + tim bay lên, tự đóng.
///
/// Trả về số sao (1..5), hoặc `null` khi bỏ qua.
class AppRatingDialog extends StatefulWidget {
  const AppRatingDialog({
    super.key,
    this.title = 'Bạn thấy trải nghiệm thế nào?',
    this.subtitle = 'Đánh giá giúp chúng tôi phục vụ bạn tốt hơn',
    this.onSubmit,
    this.lowTags = const ['Chậm', 'Khó dùng', 'Bị lỗi', 'Phí cao'],
    this.highTags = const [
      'Nhanh chóng',
      'Dễ dùng',
      'Giao diện đẹp',
      'An toàn'
    ],
    this.commentHint = 'Chia sẻ thêm (không bắt buộc)',
    this.submitText = 'Gửi đánh giá',
    this.skipText = 'Để sau',
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  });

  final String title;
  final String subtitle;

  /// Gửi đánh giá lên server. Exception → giữ dialog để thử lại.
  final Future<void> Function(int rating, List<String> tags, String? comment)?
      onSubmit;

  /// Tag cho 1–3 sao.
  final List<String> lowTags;

  /// Tag cho 4–5 sao.
  final List<String> highTags;
  final String commentHint;
  final String submitText;
  final String skipText;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppRatingDialog> createState() => _AppRatingDialogState();
}

class _AppRatingDialogState extends State<AppRatingDialog>
    with SingleTickerProviderStateMixin {
  int _rating = 0;
  final _tags = <String>{};
  final _comment = TextEditingController();
  bool _sending = false;
  bool _sent = false;
  late final AnimationController _hearts = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  final _starsKey = GlobalKey();

  @override
  void dispose() {
    _comment.dispose();
    _hearts.dispose();
    super.dispose();
  }

  void _select(int r) {
    if (r == _rating || _sent) return;
    final wasHigh = _rating >= 4;
    setState(() {
      _rating = r;
      // Tag set flips between low/high — drop tags that no longer apply.
      if ((r >= 4) != wasHigh) _tags.clear();
    });
    DialogFeedback.haptic(
      r == 5 ? DialogHaptic.medium : DialogHaptic.selection,
      enabled: widget.haptics,
    );
  }

  /// Drag across the stars to scrub the rating.
  void _scrub(Offset global) {
    final box = _starsKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final x = box.globalToLocal(global).dx;
    _select((x / box.size.width * 5).ceil().clamp(1, 5));
  }

  Future<void> _submit() async {
    if (_rating == 0 || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.onSubmit?.call(
        _rating,
        _tags.toList(),
        _comment.text.trim().isEmpty ? null : _comment.text.trim(),
      );
    } catch (_) {
      if (mounted) setState(() => _sending = false);
      return;
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = false;
      _sent = true;
    });
    DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
    if (!MediaQuery.of(context).disableAnimations) await _hearts.forward();
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) Navigator.of(context).pop(_rating);
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final tags = _rating >= 4 ? widget.highTags : widget.lowTags;

    return DialogSurface(
      onClose: _sending ? null : () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 104,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  // Continuous morph between scores.
                  tween: Tween(end: _rating.toDouble()),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  builder: (_, mood, __) => CustomPaint(
                    size: const Size.square(96),
                    painter: _FacePainter(mood: mood, wink: _sent),
                  ),
                ),
                AnimatedBuilder(
                  animation: _hearts,
                  builder: (_, __) => CustomPaint(
                    size: Size.zero,
                    painter: _HeartsPainter(_hearts.value),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              _sent ? 'Cảm ơn bạn!' : widget.title,
              key: ValueKey(_sent),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: text,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _sent ? 'Phản hồi của bạn đã được ghi nhận.' : widget.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: muted),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onHorizontalDragUpdate: (d) => _scrub(d.globalPosition),
            child: Row(
              key: _starsKey,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 1; i <= 5; i++) _star(i),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            child: _rating == 0 || _sent
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: Column(
                      children: [
                        Wrap(
                          key: ValueKey(_rating >= 4),
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final (i, t) in tags.indexed)
                              FilterChip(
                                label: Text(t),
                                selected: _tags.contains(t),
                                onSelected: (on) => setState(
                                  () => on ? _tags.add(t) : _tags.remove(t),
                                ),
                                selectedColor:
                                    widget.accentColor.withValues(alpha: 0.15),
                                checkmarkColor: widget.accentColor,
                                side: BorderSide(
                                  color: _tags.contains(t)
                                      ? widget.accentColor
                                      : muted.withValues(alpha: 0.3),
                                ),
                              )
                                  .animate(delay: (40 * i).ms)
                                  .fadeIn(duration: 200.ms)
                                  .scaleXY(
                                      begin: 0.8, curve: Curves.easeOutBack),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _comment,
                          maxLines: 3,
                          minLines: 1,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            hintText: widget.commentHint,
                            isDense: true,
                            filled: true,
                            fillColor: muted.withValues(alpha: 0.08),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 18),
          if (!_sent)
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed:
                        _sending ? null : () => Navigator.of(context).pop(),
                    child: Text(widget.skipText),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _rating == 0 || _sending ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.accentColor,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _sending
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.submitText,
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

  Widget _star(int i) {
    final on = i <= _rating;
    return Semantics(
      button: true,
      selected: on,
      label: '$i sao',
      child: GestureDetector(
        onTap: () => _select(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AnimatedScale(
            scale: on ? 1.0 : 0.85,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutBack,
            child: Icon(
              on ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 44,
              color: on
                  ? const Color(0xFFF59E0B)
                  : DialogSurface.muted(context).withValues(alpha: 0.4),
            )
                // Pop each newly lit star.
                .animate(key: ValueKey(on ? 'on$i$_rating' : 'off$i'))
                .scaleXY(
                  begin: on && i == _rating ? 1.35 : 1,
                  end: 1,
                  duration: 300.ms,
                  curve: Curves.easeOutBack,
                ),
          ),
        ),
      ),
    );
  }
}

/// Face that morphs with [mood] 0..5 (0 = neutral, not rated yet).
class _FacePainter extends CustomPainter {
  _FacePainter({required this.mood, required this.wink});

  final double mood;
  final bool wink;

  static const _stops = [
    Color(0xFFCBD5E1), // 0 neutral grey
    Color(0xFFEF4444), // 1
    Color(0xFFF97316), // 2
    Color(0xFFFACC15), // 3
    Color(0xFF84CC16), // 4
    Color(0xFF22C55E), // 5
  ];

  Color get _color {
    final m = mood.clamp(0.0, 5.0);
    final i = m.floor().clamp(0, 4);
    return Color.lerp(_stops[i], _stops[i + 1], m - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final color = _color;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [Color.lerp(color, Colors.white, 0.35)!, color],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    final ink = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = r * 0.09
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    // -1 (sad) .. 1 (happy); unrated stays neutral.
    final h = mood <= 0 ? 0.0 : ((mood - 1) / 4 * 2 - 1).clamp(-1.0, 1.0);

    // Eyes: sad eyes tilt, happy eyes become arcs (^ ^).
    for (final side in [-1.0, 1.0]) {
      final e = c + Offset(side * r * 0.36, -r * 0.18);
      if (wink && side > 0) {
        canvas.drawLine(e - Offset(r * 0.1, 0), e + Offset(r * 0.1, 0), ink);
      } else if (h > 0.55) {
        canvas.drawArc(
          Rect.fromCenter(
              center: e + Offset(0, r * 0.04),
              width: r * 0.24,
              height: r * 0.2),
          math.pi,
          math.pi,
          false,
          ink,
        );
      } else {
        canvas.drawCircle(e, r * 0.08, Paint()..color = ink.color);
        if (h < -0.3) {
          // Worried brows.
          canvas.drawLine(
            e + Offset(-side * r * 0.12, -r * 0.2),
            e + Offset(side * r * 0.08, -r * 0.14 - h * r * 0.06),
            ink..strokeWidth = r * 0.06,
          );
          ink.strokeWidth = r * 0.09;
        }
      }
    }

    // Mouth: quadratic curve bending from frown to grin.
    final mouthY = c.dy + r * 0.32;
    final w = r * (0.42 + 0.12 * h.abs());
    final mouth = Path()
      ..moveTo(c.dx - w, mouthY - h * r * 0.04)
      ..quadraticBezierTo(
          c.dx, mouthY + h * r * 0.36, c.dx + w, mouthY - h * r * 0.04);
    if (h > 0.75) {
      // Open grin.
      canvas.drawPath(mouth..close(), Paint()..color = const Color(0xFF1E293B));
    } else {
      canvas.drawPath(mouth, ink);
    }

    // Blush at the top score.
    if (h > 0.8) {
      final a = ((h - 0.8) / 0.2).clamp(0.0, 1.0);
      for (final side in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: c + Offset(side * r * 0.58, r * 0.12),
            width: r * 0.28,
            height: r * 0.16,
          ),
          Paint()..color = const Color(0xFFF472B6).withValues(alpha: 0.55 * a),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.mood != mood || old.wink != wink;
}

/// Hearts floating up and drifting sideways after submit.
class _HeartsPainter extends CustomPainter {
  _HeartsPainter(this.t);

  final double t;

  static final _rnd = math.Random(5);
  static final _hearts = List.generate(
    12,
    (_) => (
      dx: (_rnd.nextDouble() - 0.5) * 160,
      rise: 90 + _rnd.nextDouble() * 70,
      size: 10 + _rnd.nextDouble() * 10,
      delay: _rnd.nextDouble() * 0.3,
      phase: _rnd.nextDouble() * math.pi * 2,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    for (final h in _hearts) {
      final local = ((t - h.delay) / (1 - h.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final e = Curves.easeOutCubic.transform(local);
      final pos = Offset(
        h.dx * e + math.sin(local * 6 + h.phase) * 8,
        -h.rise * e,
      );
      final s = h.size * (local < 0.2 ? local / 0.2 : 1);
      final paint = Paint()
        ..color = const Color(0xFFF43F5E).withValues(alpha: 1 - local);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.drawPath(_heart(s), paint);
      canvas.restore();
    }
  }

  static Path _heart(double s) => Path()
    ..moveTo(0, s * 0.35)
    ..cubicTo(-s, -s * 0.3, -s * 0.45, -s, 0, -s * 0.45)
    ..cubicTo(s * 0.45, -s, s, -s * 0.3, 0, s * 0.35)
    ..close();

  @override
  bool shouldRepaint(_HeartsPainter old) => old.t != t;
}
