import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/core/utils/path_drawing/src/parse_path.dart';
import 'package:learnflutter/features/indicator/widgets/pull_indicator.dart';
import 'package:learnflutter/features/indicator/widgets/visual_tools.dart';
import 'package:lottie/lottie.dart';

// ── Drop of water ───────────────────────────────────────────────────────────

Widget dropWaterVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size(120, 80), _DropWaterPainter(frame));

/// A drop swells at the top, then falls and leaves ripples for as long as it loads.
class _DropWaterPainter extends FramePainter {
  const _DropWaterPainter(super.frame);

  static const _color = Color(0xFF0EA5E9);
  static const double _surface = 64;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    if (frame.done > 0) {
      _ripples(canvas, x, frame.done);
      drawCheck(canvas, Offset(x, 30), 26, frame.done, strokeOf(_color, 4));
    } else if (frame.isLoading) {
      final fall = spanOf(frame.loop, 0, 0.45);
      if (fall < 1) _drop(canvas, Offset(x, 8 + (_surface - 16) * fall * fall), 1);
      _ripples(canvas, x, spanOf(frame.loop, 0.42, 1));
    } else {
      _drop(canvas, Offset(x, 8), frame.progress);
    }
  }

  void _drop(Canvas canvas, Offset top, double scale) {
    final radius = 11 * scale;
    final center = top + Offset(0, 14 * scale);
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy - 6 * scale)
        ..quadraticBezierTo(center.dx - radius, center.dy - radius, center.dx - radius, center.dy)
        ..arcToPoint(center + Offset(radius, 0), radius: Radius.circular(radius), clockwise: false)
        ..quadraticBezierTo(center.dx + radius, center.dy - radius, top.dx, top.dy - 6 * scale),
      Paint()..color = _color,
    );
  }

  void _ripples(Canvas canvas, double x, double t) {
    if (t <= 0 || t >= 1) return;
    for (final delay in const [0.0, 0.25]) {
      final spread = spanOf(t, delay, 1);
      if (spread == 0) continue;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, _surface), width: 100 * spread, height: 18 * spread),
        strokeOf(_color.withValues(alpha: 1 - spread), 2),
      );
    }
  }
}

// ── Ice cream ───────────────────────────────────────────────────────────────

Widget iceCreamVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size(80, 110), _IceCreamPainter(frame));

/// Pulling piles up three scoops, loading makes them wobble, finishing adds the cherry.
class _IceCreamPainter extends FramePainter {
  const _IceCreamPainter(super.frame);

  static const _scoops = [Color(0xFFF9A8D4), Color(0xFF6EE7B7), Color(0xFF92400E)];
  static const double _scoopRadius = 15;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final tip = Offset(x, size.height - 2);
    final rim = size.height - 42;
    final sway = frame.isLoading ? math.sin(frame.loop * 2 * math.pi) : 0.0;

    canvas
      ..save()
      ..translate(tip.dx, tip.dy)
      ..rotate(sway * 0.1)
      ..translate(-tip.dx, -tip.dy);

    final cone = Path()
      ..moveTo(x - 17, rim)
      ..lineTo(x + 17, rim)
      ..lineTo(tip.dx, tip.dy)
      ..close();
    canvas
      ..drawPath(cone, Paint()..color = const Color(0xFFF59E0B))
      ..save()
      ..clipPath(cone);
    final waffle = strokeOf(const Color(0xFFB45309), 1.2);
    for (var i = -3; i <= 5; i++) {
      canvas
        ..drawLine(Offset(x - 24 + i * 9, rim), Offset(x + i * 9, rim + 42), waffle)
        ..drawLine(Offset(x + 24 - i * 9, rim), Offset(x - i * 9, rim + 42), waffle);
    }
    canvas.restore();

    for (final (index, color) in _scoops.indexed) {
      // One after another over the pull, each with a little overshoot.
      final start = 0.2 + index * 0.25;
      final scale = Curves.easeOutBack.transform(spanOf(frame.progress, start, start + 0.3));
      if (scale <= 0) continue;
      final lag = frame.isLoading ? math.sin(frame.loop * 2 * math.pi - index * 0.6) : 0.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x + lag * index * 1.8, rim - 6 - index * 17),
          width: _scoopRadius * 2 * scale * (1 + lag.abs() * 0.06),
          height: _scoopRadius * 2 * scale * (1 - lag.abs() * 0.06),
        ),
        Paint()..color = color,
      );
    }

    if (frame.done > 0) {
      final drop = Curves.bounceOut.transform(frame.done);
      final cherry = Offset(x, rim - 60 - 20 * (1 - drop));
      canvas
        ..drawPath(
          Path()
            ..moveTo(cherry.dx, cherry.dy - 4)
            ..quadraticBezierTo(cherry.dx + 2, cherry.dy - 11, cherry.dx + 8, cherry.dy - 11),
          strokeOf(const Color(0xFF15803D), 1.6),
        )
        ..drawCircle(cherry, 5.5, Paint()..color = const Color(0xFFDC2626));
    }
    canvas.restore();
  }
}

// ── Arrow ───────────────────────────────────────────────────────────────────

Widget arrowVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size.square(44), _ArrowPainter(frame, Theme.of(context).colorScheme.primary));

/// The arrow flips once it is time to let go, then bends into a spinner and a tick.
class _ArrowPainter extends FramePainter {
  const _ArrowPainter(super.frame, this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final pen = strokeOf(color, 3);
    final ring = Rect.fromCircle(center: center, radius: 18);
    if (frame.done > 0) {
      canvas.drawArc(ring, 0, 2 * math.pi, false, pen);
      drawCheck(canvas, center, 16, frame.done, pen);
      return;
    }
    if (frame.isLoading) {
      canvas.drawArc(ring, frame.loop * 2 * math.pi, math.pi * 1.3, false, pen);
      return;
    }
    final flip = Curves.easeInOut.transform(spanOf(frame.progress, 0.75, 1));
    canvas
      ..drawArc(ring, -math.pi / 2, frame.progress * 2 * math.pi, false, pen)
      ..translate(center.dx, center.dy)
      ..rotate(flip * math.pi)
      ..drawPath(
        Path()
          ..moveTo(0, -8)
          ..lineTo(0, 8)
          ..moveTo(-6, 2)
          ..lineTo(0, 8)
          ..lineTo(6, 2),
        pen,
      );
  }
}

// ── House ───────────────────────────────────────────────────────────────────

Widget homeVisual(BuildContext context, PullFrame frame) =>
    paintVisual(const Size.square(44), _HomePainter(frame, Theme.of(context).colorScheme));

/// Traces the outline of a house, chases along it while loading, then fills it in.
class _HomePainter extends FramePainter {
  const _HomePainter(super.frame, this.colors);

  static final _house = parseSvgPathData(
    'M13 19H19V9.97815L12 4.53371L5 9.97815V19H11V13H13V19ZM21 20C21 20.5523 20.5523 21 20 '
    '21H4C3.44772 21 3 20.5523 3 20V9.48907C3 9.18048 3.14247 8.88917 3.38606 8.69972L11.3861 '
    '2.47749C11.7472 2.19663 12.2528 2.19663 12.6139 2.47749L20.6139 8.69972C20.8575 8.88917 21 '
    '9.18048 21 9.48907V20Z',
  );

  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final pen = strokeOf(colors.primary, 1.2);
    canvas.drawPath(_house, strokeOf(colors.outlineVariant, 0.6));
    if (frame.isLoading) {
      for (final metric in _house.computeMetrics()) {
        final start = frame.loop * metric.length;
        final end = start + metric.length * 0.4;
        canvas.drawPath(metric.extractPath(start, math.min(end, metric.length)), pen);
        // The outline is closed: what runs past its end goes on from the start.
        if (end > metric.length) {
          canvas.drawPath(metric.extractPath(0, end - metric.length), pen);
        }
      }
      return;
    }
    drawPartly(canvas, _house, frame.progress, pen);
    if (frame.done > 0) {
      canvas.drawPath(
        _house,
        Paint()..color = colors.primary.withValues(alpha: frame.done),
      );
    }
  }
}

// ── Lottie ──────────────────────────────────────────────────────────────────

Widget lottieVisual(BuildContext context, PullFrame frame) => SizedBox.square(
      dimension: 90,
      child: frame.done > 0
          // The animation ends on an empty frame.
          ? Transform.scale(
              scale: Curves.easeOutBack.transform(frame.done),
              child: const Icon(Icons.check_circle_rounded, size: 40, color: Color(0xFF0EA5E9)),
            )
          : Lottie.asset(
              'assets/lottie/refresh_water_drop.json',
              // The finger scrubs the first part, loading plays it all.
              controller: AlwaysStoppedAnimation(
                frame.isLoading ? frame.loop : frame.progress * 0.4,
              ),
            ),
    );

// ── Fetch more ──────────────────────────────────────────────────────────────

Widget fetchMoreVisual(BuildContext context, PullFrame frame) {
  final colors = Theme.of(context).colorScheme;
  final (icon, text) = frame.done > 0
      ? (Icon(Icons.check_circle_rounded, color: colors.primary), 'Đã tải thêm')
      : frame.isLoading
          ? (
              const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              'Đang tải...',
            )
          : (
              Transform.rotate(
                angle: math.pi * spanOf(frame.progress, 0.75, 1),
                child: Icon(Icons.arrow_upward_rounded, color: colors.primary),
              ),
              frame.progress < 1 ? 'Kéo lên để tải thêm' : 'Thả ra để tải',
            );
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [icon, const SizedBox(width: 10), Text(text)],
  );
}
