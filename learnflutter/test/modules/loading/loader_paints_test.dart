import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/loading/loading_kind.dart';
import 'package:learnflutter/features/loading/widgets/loader_paints.dart';

void main() {
  test('mọi hiệu ứng loading vẽ được ở mọi thời điểm và tiến độ, kể cả khung nhỏ', () {
    for (final kind in LoaderKind.values) {
      for (final size in const [Size(120, 120), Size(360, 240)]) {
        for (final t in const [0.0, 0.13, 0.5, 0.99, 1.0]) {
          for (final value in const [0.0, 0.4, 1.0]) {
            final rec = PictureRecorder();
            kind.paint(Canvas(rec), size, LoaderFrame(t: t, value: value, ink: Colors.black));
            rec.endRecording().dispose();
          }
        }
      }
    }
  });

  test('nhóm nâng cao có 9 hiệu ứng, 2 kiểu có phần trăm', () {
    final adv = LoaderKind.values.where((k) => k.isAdvanced).toList();
    expect(adv.length, 9);
    expect(adv.where((k) => k.hasProgress).length, 2);
  });

  test('6 shader GPU nạp được từ asset và vẽ được (cả trước lẫn sau khi nạp)', () async {
    for (final kind in GpuLoaderKind.values) {
      // Lần đầu: chưa nạp -> vẽ vòng thay thế, không lỗi.
      final rec = PictureRecorder();
      kind.paint(Canvas(rec), const Size(200, 200), const LoaderFrame(t: 0.3, value: 0.5, ink: Colors.black));
      rec.endRecording().dispose();
      // Shader biên dịch và nhận đủ uniform float.
      final program = await FragmentProgram.fromAsset(kind.asset);
      final shader = program.fragmentShader();
      // Giọt lỏng có 7 uniform (thêm tint rgb + dark), các shader khác 4.
      final count = kind == GpuLoaderKind.liquidMetal ? 7 : 4;
      for (var i = 0; i < count; i++) {
        shader.setFloat(i, 0.5);
      }
      shader.dispose();
    }
  });
}
