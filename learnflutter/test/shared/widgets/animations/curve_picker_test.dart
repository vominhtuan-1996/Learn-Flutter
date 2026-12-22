import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/shared/widgets/animations/curve_picker.dart';

void main() {
  test('SpringCurve: 0→1, nảy vượt đích khi damping < 1, gần đích ở cuối', () {
    final bouncy = SpringCurve(dampingRatio: 0.3, stiffness: 300);
    expect(bouncy.transform(0), 0);
    expect(bouncy.transform(1), 1);
    final samples = [for (var i = 1; i < 100; i++) bouncy.transform(i / 100)];
    expect(samples.reduce((a, b) => a > b ? a : b), greaterThan(1.05)); // overshoot
    expect((bouncy.transform(0.99) - 1).abs(), lessThan(0.01)); // đã đứng yên gần cuối
  });

  test('SpringCurve: damping >= 1 không vượt đích', () {
    final critical = SpringCurve(dampingRatio: 1.2, stiffness: 300);
    for (var i = 1; i < 100; i++) {
      expect(critical.transform(i / 100), lessThanOrEqualTo(1.0005));
    }
  });
}
