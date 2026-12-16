import 'dart:math';

import 'package:flutter/material.dart';

/// Built-in pictures drawn in code, so the game needs no image assets.
enum PuzzlePicture {
  sunset('Hoàng hôn'),
  nightSea('Biển đêm'),
  mosaic('Hình khối');

  const PuzzlePicture(this.label);
  final String label;

  CustomPainter get painter => switch (this) {
        PuzzlePicture.sunset => _SunsetPainter(),
        PuzzlePicture.nightSea => _NightSeaPainter(),
        PuzzlePicture.mosaic => _MosaicPainter(),
      };
}

class _SunsetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2E1A47), Color(0xFFE8505B), Color(0xFFF9D56E)],
        ).createShader(rect),
    );
    canvas.drawCircle(Offset(w * 0.68, h * 0.48), w * 0.14,
        Paint()..color = const Color(0xFFFFF1B5));

    void ridge(double base, double amp, double phase, Color color) {
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += w / 40) {
        path.lineTo(
            x,
            h * base -
                sin(x / w * 7 + phase) * h * amp -
                sin(x / w * 17 + phase) * h * amp * 0.3);
      }
      canvas.drawPath(
          path
            ..lineTo(w, h)
            ..close(),
          Paint()..color = color);
    }

    ridge(0.62, 0.08, 0.5, const Color(0xFF8E3B5C));
    ridge(0.72, 0.06, 2.1, const Color(0xFF5B2350));
    ridge(0.84, 0.05, 4.0, const Color(0xFF2B1236));
    // Lake with sun reflection stripes.
    canvas.drawRect(Rect.fromLTWH(0, h * 0.9, w, h * 0.1),
        Paint()..color = const Color(0xFF1B0F2B));
    final stripe = Paint()..color = const Color(0x99FFF1B5);
    for (var i = 0; i < 4; i++) {
      final y = h * (0.915 + i * 0.022);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(w * 0.68, y),
                width: w * (0.2 - i * 0.04),
                height: h * 0.008),
            const Radius.circular(4)),
        stripe,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NightSeaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF050B2E), Color(0xFF1E3A8A), Color(0xFF0EA5E9)],
        ).createShader(rect),
    );
    final random = Random(7);
    final star = Paint()..color = Colors.white;
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(
          Offset(random.nextDouble() * w, random.nextDouble() * h * 0.55),
          random.nextDouble() * 1.8 + 0.4,
          star);
    }
    final moon = Offset(w * 0.25, h * 0.22);
    canvas.drawCircle(moon, w * 0.11, Paint()..color = const Color(0x33FFFFFF));
    canvas.drawCircle(moon, w * 0.08, Paint()..color = const Color(0xFFFDF6D8));
    canvas.drawCircle(moon + Offset(w * 0.03, -w * 0.015), w * 0.07,
        Paint()..color = const Color(0xFF0B1647));

    const waves = [
      Color(0xFF1D4ED8),
      Color(0xFF1E40AF),
      Color(0xFF172554),
      Color(0xFF0B1238)
    ];
    for (var i = 0; i < waves.length; i++) {
      final base = h * (0.6 + i * 0.1);
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += w / 40) {
        path.lineTo(x, base + sin(x / w * 2 * pi * (2 + i) + i) * h * 0.025);
      }
      canvas.drawPath(
          path
            ..lineTo(w, h)
            ..close(),
          Paint()..color = waves[i]);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MosaicPainter extends CustomPainter {
  static const _palette = [
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFFFF7ED));
    final random = Random(3);
    const cells = 6;
    final cw = w / cells, ch = h / cells;
    for (var r = 0; r < cells; r++) {
      for (var c = 0; c < cells; c++) {
        final paint = Paint()
          ..color = _palette[random.nextInt(_palette.length)];
        final cell = Rect.fromLTWH(c * cw, r * ch, cw, ch).deflate(cw * 0.08);
        switch (random.nextInt(3)) {
          case 0:
            canvas.drawCircle(cell.center, cell.width / 2, paint);
          case 1:
            canvas.drawRRect(
                RRect.fromRectAndRadius(cell, Radius.circular(cw * 0.15)),
                paint);
          default:
            canvas.drawPath(
                Path()
                  ..moveTo(cell.left, cell.bottom)
                  ..lineTo(cell.center.dx, cell.top)
                  ..lineTo(cell.right, cell.bottom)
                  ..close(),
                paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
