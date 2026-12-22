import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'loader_paints.dart' show LoaderFrame;

// Hiệu ứng loading nâng cao: 3D, hạt và sóng. Mọi chuyển động lặp đúng số vòng nguyên
// trong một chu kỳ t (0..1) nên khung t = 1 trùng khung t = 0, không bị giật khi lặp.

const _tau = math.pi * 2;
const _golden = 2.399963229728653; // góc vàng (rad)
const _palette = [
  Color(0xFFF97316),
  Color(0xFFEC4899),
  Color(0xFF8B5CF6),
  Color(0xFF3B82F6),
  Color(0xFF14B8A6),
];

Color _along(double f) {
  final x = (f.clamp(0.0, 1.0)) * (_palette.length - 1);
  final i = x.floor().clamp(0, _palette.length - 2);
  return Color.lerp(_palette[i], _palette[i + 1], x - i)!;
}

Paint _stroke(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeWidth = width
  ..color = color;

void _label(Canvas canvas, Offset center, String text, double size, Color color) {
  final p = TextPainter(
    text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800)),
    textDirection: TextDirection.ltr,
  )..layout();
  p.paint(canvas, center - p.size.center(Offset.zero));
  p.dispose();
}

/// Điểm 3D quay quanh trục Y rồi nghiêng quanh trục X; trả (x, y, z) đã chiếu, z ∈ [-1, 1].
(double, double, double) _rotate(double x, double y, double z, double yaw, double pitch) {
  final x1 = x * math.cos(yaw) + z * math.sin(yaw);
  final z1 = -x * math.sin(yaw) + z * math.cos(yaw);
  final y2 = y * math.cos(pitch) - z1 * math.sin(pitch);
  final z2 = y * math.sin(pitch) + z1 * math.cos(pitch);
  return (x1, y2, z2);
}

/// Chuỗi xoắn kép: hai sợi hạt xoay quanh trục ngang, hạt ở xa nhỏ và mờ hơn.
void dnaLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  const pairs = 13;
  final amp = s * 0.26;
  final dots = <(double z, Offset p, Color color)>[];
  for (var i = 0; i < pairs; i++) {
    final x = c.dx + (i / (pairs - 1) - 0.5) * s * 0.84;
    final phase = i * 0.5 + frame.t * _tau;
    final a = Offset(x, c.dy + amp * math.sin(phase)), b = Offset(x, c.dy - amp * math.sin(phase));
    final z = math.cos(phase);
    canvas.drawLine(a, b, _stroke(frame.ink.withValues(alpha: 0.12 + 0.12 * (1 - z.abs())), s * 0.008));
    dots
      ..add((z, a, _palette[1]))
      ..add((-z, b, _palette[3]));
  }
  dots.sort((p, q) => p.$1.compareTo(q.$1));
  for (final (z, p, color) in dots) {
    final depth = (z + 1) / 2;
    canvas.drawCircle(p, s * (0.022 + 0.02 * depth), Paint()..color = color.withValues(alpha: 0.35 + 0.65 * depth));
  }
}

/// Quả cầu hạt: 140 điểm rải đều (xoắn Fibonacci) quay trong không gian.
void sphereLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  const n = 140;
  final pts = <(double, Offset, double)>[];
  for (var k = 0; k < n; k++) {
    final y = 1 - 2 * (k + 0.5) / n;
    final r = math.sqrt(1 - y * y);
    final th = k * _golden;
    final (x2, y2, z2) = _rotate(math.cos(th) * r, y, math.sin(th) * r, frame.t * _tau, 0.45);
    // Nhịp thở nhẹ: phồng 2 lần mỗi vòng.
    final breathe = 1 + 0.06 * math.sin(frame.t * _tau * 2 + y * 3);
    pts.add((z2, c + Offset(x2, -y2) * s * 0.38 * breathe, (y + 1) / 2));
  }
  pts.sort((a, b) => a.$1.compareTo(b.$1));
  for (final (z, p, hue) in pts) {
    final depth = (z + 1) / 2;
    canvas.drawCircle(
        p, s * (0.006 + 0.012 * depth), Paint()..color = _along(hue).withValues(alpha: 0.25 + 0.75 * depth));
  }
}

/// Siêu khối: hai khối lập phương lồng nhau quay ngược chiều, nối các đỉnh tương ứng.
void tesseractLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  const verts = [
    [-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1], //
    [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1],
  ];
  const edges = [
    [0, 1], [1, 2], [2, 3], [3, 0], [4, 5], [5, 6], [6, 7], [7, 4], [0, 4], [1, 5], [2, 6], [3, 7], //
  ];
  List<Offset> project(double scale, double yaw, double pitch) => [
        for (final v in verts)
          () {
            final (x, y, z) = _rotate(v[0].toDouble(), v[1].toDouble(), v[2].toDouble(), yaw, pitch);
            final persp = 3 / (3.6 - z);
            return c + Offset(x, y) * s * scale * persp;
          }(),
      ];
  final outer = project(0.2, frame.t * _tau, frame.t * _tau * 2);
  final inner = project(0.1 + 0.025 * math.sin(frame.t * _tau * 2), -frame.t * _tau * 2, frame.t * _tau);
  final glow = _stroke(_palette[2].withValues(alpha: 0.35), s * 0.03)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02);
  for (final pass in [glow, null]) {
    for (final e in edges) {
      canvas.drawLine(outer[e[0]], outer[e[1]], pass ?? _stroke(_palette[2], s * 0.012));
      canvas.drawLine(inner[e[0]], inner[e[1]], pass ?? _stroke(_palette[4], s * 0.01));
    }
    for (var i = 0; i < 8; i++) {
      canvas.drawLine(outer[i], inner[i], pass ?? _stroke(_palette[1].withValues(alpha: 0.6), s * 0.006));
    }
  }
}

/// Lỗ đen: hạt xoắn ốc rơi dần vào tâm, nhanh hơn khi càng gần.
void vortexLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  canvas.drawCircle(
    c,
    s * 0.2,
    Paint()
      ..shader = RadialGradient(colors: [
        _palette[2].withValues(alpha: 0.5),
        _palette[1].withValues(alpha: 0.15),
        Colors.transparent,
      ], stops: const [
        0.35,
        0.6,
        1
      ]).createShader(Rect.fromCircle(center: c, radius: s * 0.2)),
  );
  const n = 110;
  for (var i = 0; i < n; i++) {
    final life = (frame.t + i / n) % 1; // 0 = vừa sinh ở rìa, 1 = chạm tâm
    final r = s * 0.44 * math.pow(1 - life, 1.4);
    final angle = i * _golden + life * life * _tau * 1.5;
    final p = c + Offset.fromDirection(angle, r.toDouble());
    canvas.drawCircle(
        p, s * 0.012 * (1 - life * 0.7), Paint()..color = _along(i / n).withValues(alpha: math.sin(life * math.pi)));
  }
  canvas.drawCircle(c, s * 0.07, Paint()..color = const Color(0xFF05010D));
  canvas.drawCircle(c, s * 0.075, _stroke(_palette[0].withValues(alpha: 0.8), s * 0.008));
}

/// Sóng con lắc: 10 quả lắc có tần số liền nhau, lúc lệch pha lúc trùng pha tạo hình sóng.
void pendulumWaveLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  const n = 10;
  final top = c.dy - s * 0.42;
  for (var j = 0; j < n; j++) {
    final y = top + s * 0.08 * (j + 1);
    // j + 2 vòng nguyên mỗi chu kỳ => toàn bộ hệ trở về vị trí ban đầu khi t = 1.
    final x = c.dx + s * 0.38 * math.cos(frame.t * _tau * (j + 2));
    canvas.drawLine(Offset(c.dx, y), Offset(x, y), _stroke(frame.ink.withValues(alpha: 0.08), s * 0.004));
    canvas.drawCircle(Offset(x, y), s * 0.028, Paint()..color = _along(j / (n - 1)));
  }
}

/// Bộ cân bằng âm: cột nhảy theo nhịp kèm bóng phản chiếu mờ phía dưới.
void equalizerLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  const bars = 9;
  final w = s * 0.07, gap = s * 0.025;
  final left = c.dx - (bars * w + (bars - 1) * gap) / 2;
  final base = c.dy + s * 0.08;
  for (var i = 0; i < bars; i++) {
    final k = 1 + i % 3; // 1..3 nhịp mỗi chu kỳ
    final h = s * (0.08 + 0.3 * math.sin(frame.t * _tau * k + i * 0.9).abs());
    final rect =
        RRect.fromLTRBR(left + i * (w + gap), base - h, left + i * (w + gap) + w, base, Radius.circular(w / 2));
    final color = _along(i / (bars - 1));
    canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [color, color.withValues(alpha: 0.6)]).createShader(rect.outerRect));
    canvas.drawRRect(
      RRect.fromLTRBR(rect.left, base + gap, rect.right, base + gap + h * 0.35, Radius.circular(w / 2)),
      Paint()..color = color.withValues(alpha: 0.18),
    );
  }
}

/// Vẽ hoa văn spirograph: một vệt sáng chạy dọc đường cong khép kín, đuôi mờ dần.
void spirographLoader(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  const big = 5.0, small = 3.0, pen = 5.0; // đường hypotrochoid khép kín sau 3 vòng
  const turns = 3;
  Offset at(double u) {
    final x = (big - small) * math.cos(u) + pen * math.cos((big - small) / small * u);
    final y = (big - small) * math.sin(u) - pen * math.sin((big - small) / small * u);
    return c + Offset(x, y) * (s * 0.42 / (big - small + pen));
  }

  // Đường mờ toàn bộ làm nền.
  final full = Path()..moveTo(at(0).dx, at(0).dy);
  for (var u = 0.0; u <= _tau * turns; u += 0.03) {
    full.lineTo(at(u).dx, at(u).dy);
  }
  canvas.drawPath(full, _stroke(frame.ink.withValues(alpha: 0.06), s * 0.006));
  final head = frame.t * _tau * turns;
  const tail = _tau * turns * 0.3;
  const steps = 90;
  for (var k = 0; k < steps; k++) {
    final u0 = head - tail * (1 - k / steps), u1 = head - tail * (1 - (k + 1) / steps);
    final f = k / steps;
    canvas.drawLine(at(u0), at(u1), _stroke(_along(f).withValues(alpha: f), s * (0.004 + 0.014 * f)));
  }
  canvas.drawCircle(at(head), s * 0.022, Paint()..color = Colors.white);
  canvas.drawCircle(at(head), s * 0.04, Paint()..color = _palette[1].withValues(alpha: 0.35));
}

/// Pin đang sạc: mức pin đổi màu đỏ -> xanh, bọt khí nổi lên, tia sét nhấp nháy.
void batteryProgress(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  final v = frame.value.clamp(0.0, 1.0);
  final body =
      RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: s * 0.42, height: s * 0.7), Radius.circular(s * 0.07));
  final cap = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset(c.dx, body.top - s * 0.03), width: s * 0.16, height: s * 0.06),
    Radius.circular(s * 0.02),
  );
  canvas.drawRRect(cap, Paint()..color = frame.ink.withValues(alpha: 0.5));
  final inner = body.deflate(s * 0.03);
  final color = Color.lerp(const Color(0xFFEF4444), const Color(0xFF22C55E), Curves.easeIn.transform(v))!;
  canvas.save();
  canvas.clipRRect(inner);
  final level = inner.bottom - inner.height * v;
  canvas.drawRect(Rect.fromLTRB(inner.left, level, inner.right, inner.bottom), Paint()..color = color);
  for (var i = 0; i < 7; i++) {
    final life = (frame.t * 2 + i / 7) % 1; // 2 lượt mỗi chu kỳ
    final y = inner.bottom - (inner.bottom - level) * life;
    final x = inner.left + inner.width * (0.15 + 0.7 * ((i * 0.37) % 1)) + s * 0.01 * math.sin(life * _tau);
    if (y > level) {
      canvas.drawCircle(Offset(x, y), s * 0.012, Paint()..color = Colors.white.withValues(alpha: 0.5 * (1 - life)));
    }
  }
  canvas.restore();
  canvas.drawRRect(body, _stroke(frame.ink.withValues(alpha: 0.7), s * 0.025));
  if (v < 1) {
    final blink = 0.5 + 0.5 * math.sin(frame.t * _tau * 2);
    final bolt = Path()
      ..moveTo(c.dx + s * 0.03, c.dy - s * 0.2)
      ..lineTo(c.dx - s * 0.08, c.dy + s * 0.02)
      ..lineTo(c.dx, c.dy + s * 0.02)
      ..lineTo(c.dx - s * 0.03, c.dy + s * 0.2)
      ..lineTo(c.dx + s * 0.08, c.dy - s * 0.03)
      ..lineTo(c.dx, c.dy - s * 0.03)
      ..close();
    canvas.drawPath(bolt, Paint()..color = Colors.white.withValues(alpha: 0.55 + 0.45 * blink));
  }
  _label(canvas, Offset(c.dx, body.bottom + s * 0.08), '${(v * 100).round()}%', s * 0.1, frame.ink);
}

/// Đồng hồ tốc độ: cung 240° tô dần theo tiến độ, kim rung nhẹ khi chưa xong.
void gaugeProgress(Canvas canvas, Size size, LoaderFrame frame) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero).translate(0, s * 0.06);
  final v = frame.value.clamp(0.0, 1.0);
  final r = s * 0.38;
  const start = math.pi * 5 / 6, sweep = math.pi * 4 / 3;
  final rect = Rect.fromCircle(center: c, radius: r);
  canvas.drawArc(rect, start, sweep, false, _stroke(frame.ink.withValues(alpha: 0.1), s * 0.06));
  canvas.drawArc(
    rect,
    start,
    sweep * v,
    false,
    _stroke(Colors.white, s * 0.06)
      ..shader = SweepGradient(
        startAngle: start,
        endAngle: start + sweep,
        colors: const [Color(0xFF22C55E), Color(0xFFFACC15), Color(0xFFEF4444)],
        transform: const GradientRotation(0),
      ).createShader(rect),
  );
  for (var i = 0; i <= 12; i++) {
    final a = start + sweep * i / 12;
    final major = i % 3 == 0;
    canvas.drawLine(
      c + Offset.fromDirection(a, r - s * (major ? 0.1 : 0.075)),
      c + Offset.fromDirection(a, r - s * 0.05),
      _stroke(frame.ink.withValues(alpha: major ? 0.7 : 0.35), s * (major ? 0.012 : 0.007)),
    );
  }
  final wobble = v < 1 ? 0.03 * math.sin(frame.t * _tau * 6) * (1 - v) : 0.0;
  final needle = start + sweep * v + wobble;
  canvas.drawLine(c, c + Offset.fromDirection(needle, r * 0.78), _stroke(const Color(0xFFEF4444), s * 0.018));
  canvas.drawCircle(c, s * 0.035, Paint()..color = frame.ink);
  _label(canvas, c.translate(0, s * 0.18), '${(v * 100).round()}', s * 0.13, frame.ink);
  _label(canvas, c.translate(0, s * 0.27), '%', s * 0.06, frame.ink.withValues(alpha: 0.6));
}
