import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'loader_paints.dart' show LoaderFrame, LoaderPaint;

/// Loader chạy bằng fragment shader trên GPU (thư mục shaders/loaders).
/// Shader nạp bất đồng bộ lần đầu; trong lúc chờ (vài chục ms) vẽ một vòng mờ thay thế.
/// Uniform: uSize (2 float), uT, uValue — xem phần đầu mỗi file .frag.
LoaderPaint shaderLoader(String asset, {bool showPercent = false}) {
  return (Canvas canvas, Size size, LoaderFrame frame) {
    final program = _ShaderCache.get(asset);
    if (program == null) {
      canvas.drawCircle(
        size.center(Offset.zero),
        size.shortestSide * 0.3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = frame.ink.withValues(alpha: 0.15),
      );
      return;
    }
    final shader = program.fragmentShader()
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, frame.t)
      ..setFloat(3, frame.value.clamp(0.0, 1.0));
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
    if (showPercent) {
      final s = size.shortestSide;
      final tp = TextPainter(
        text: TextSpan(
          text: '${(frame.value * 100).round()}%',
          style: TextStyle(color: frame.ink, fontSize: math.max(10, s * 0.13), fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, size.center(Offset.zero) - tp.size.center(Offset.zero));
      tp.dispose();
    }
  };
}

class _ShaderCache {
  static final _programs = <String, ui.FragmentProgram>{};
  static final _loading = <String>{};

  static ui.FragmentProgram? get(String asset) {
    final p = _programs[asset];
    if (p == null && _loading.add(asset)) {
      ui.FragmentProgram.fromAsset(asset).then(
        (prog) => _programs[asset] = prog,
        // Giữ trong _loading để không thử lại liên tục; vòng mờ thay thế vẫn hiện.
        onError: (Object e) => debugPrint('Không nạp được shader $asset: $e'),
      );
    }
    return p;
  }
}
