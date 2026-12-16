import 'package:flutter/material.dart';

/// Curved, glowing projection screen drawn above the seat map.
class ScreenArcPainter extends CustomPainter {
  const ScreenArcPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final arc = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(size.width / 2, 0, size.width, size.height);
    canvas.drawPath(
      arc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = color.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(
      arc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(ScreenArcPainter old) => old.color != color;
}
