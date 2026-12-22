import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/rubik_solver/domain/face_extractor.dart';

void main() {
  test('orderCorners sắp đúng TL, TR, BR, BL dù đầu vào lộn xộn và hơi nghiêng', () {
    const tl = Offset(110, 95), tr = Offset(410, 120), br = Offset(395, 420), bl = Offset(90, 400);
    expect(orderCorners([br, tl, bl, tr]), [tl, tr, br, bl]);
  });

  test('quadPoint nội suy song tuyến: góc và tâm đúng vị trí', () {
    const q = [Offset(0, 0), Offset(300, 0), Offset(300, 300), Offset(0, 300)];
    expect(quadPoint(q, 0, 0), q[0]);
    expect(quadPoint(q, 1, 1), q[2]);
    expect(quadPoint(q, 0.5, 0.5), const Offset(150, 150));
    expect(quadPoint(q, 1 / 3, 0), const Offset(100, 0));
  });

  test('boundingAspect: vuông ~1, dẹt lệch xa 1', () {
    expect(boundingAspect(const [Offset(0, 0), Offset(10, 0), Offset(10, 10), Offset(0, 10)]), 1);
    expect(boundingAspect(const [Offset(0, 0), Offset(40, 0), Offset(40, 10), Offset(0, 10)]), 4);
  });
}
