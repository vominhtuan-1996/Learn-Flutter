import 'package:flutter/material.dart';
import 'package:learnflutter/features/indicator/widgets/pull_indicator.dart';

/// Share of [t] between [start] and [end], from 0 to 1.
double spanOf(double t, double start, double end) => ((t - start) / (end - start)).clamp(0.0, 1.0);

Widget paintVisual(Size size, CustomPainter painter) => CustomPaint(size: size, painter: painter);

Paint strokeOf(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width
  ..color = color;

/// Draws the first [share] of [path].
void drawPartly(Canvas canvas, Path path, double share, Paint paint) {
  for (final metric in path.computeMetrics()) {
    canvas.drawPath(metric.extractPath(0, metric.length * share), paint);
  }
}

void drawCheck(Canvas canvas, Offset center, double size, double share, Paint paint) {
  final check = Path()
    ..moveTo(center.dx - size * 0.5, center.dy)
    ..lineTo(center.dx - size * 0.12, center.dy + size * 0.36)
    ..lineTo(center.dx + size * 0.5, center.dy - size * 0.36);
  drawPartly(canvas, check, share, paint);
}

abstract class FramePainter extends CustomPainter {
  const FramePainter(this.frame);

  final PullFrame frame;

  @override
  bool shouldRepaint(FramePainter oldDelegate) => true;
}
