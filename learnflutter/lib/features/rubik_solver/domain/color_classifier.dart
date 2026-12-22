import 'dart:math' as math;

/// Màu một ô trong không gian CIE Lab (so khoảng cách gần với mắt người hơn RGB/HSV).
class Lab {
  const Lab(this.l, this.a, this.b);
  final double l, a, b;

  factory Lab.fromRgb(int r, int g, int bl) {
    double lin(int c) {
      final v = c / 255;
      return v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    }

    final R = lin(r), G = lin(g), B = lin(bl);
    final x = (R * 0.4124 + G * 0.3576 + B * 0.1805) / 0.95047;
    final y = R * 0.2126 + G * 0.7152 + B * 0.0722;
    final z = (R * 0.0193 + G * 0.1192 + B * 0.9505) / 1.08883;
    double f(double t) => t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
    return Lab(116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z)));
  }

  double distance(Lab o) => math.sqrt(math.pow(l - o.l, 2) + math.pow(a - o.a, 2) + math.pow(b - o.b, 2));

  /// Khoảng cách giảm trọng số độ sáng: bóng đổ / ánh đèn làm L dao động mạnh hơn sắc độ.
  double colorDistance(Lab o) => math.sqrt(math.pow((l - o.l) * 0.5, 2) + math.pow(a - o.a, 2) + math.pow(b - o.b, 2));
}

/// Gán 54 mẫu màu (6 mặt × 9 ô, thứ tự U R F D L B) về 6 mặt.
///
/// Ô tâm của mỗi mặt là "mốc" của màu đó. Mỗi mặt nhận đúng 9 ô: duyệt mọi cặp (ô, mặt) theo
/// khoảng cách tăng dần, gán nếu ô chưa có mặt và mặt chưa đủ 9. Cách gán cân bằng này chịu
/// ánh sáng lệch tốt hơn ngưỡng cố định, nhất là cặp đỏ/cam và trắng/vàng.
List<int> classifyFacelets(List<Lab> samples) {
  if (samples.length != 54) throw ArgumentError('Cần 54 mẫu, nhận ${samples.length}');
  var centroids = [for (var face = 0; face < 6; face++) samples[face * 9 + 4]];
  var result = _assign(samples, centroids);
  // K-means cân bằng: mốc ban đầu là ô tâm (1 mẫu, dễ lệch), sau đó dùng trung bình 9 ô của cụm.
  for (var iter = 0; iter < 6; iter++) {
    centroids = [
      for (var face = 0; face < 6; face++)
        _mean([
          for (var i = 0; i < 54; i++)
            if (result[i] == face) samples[i]
        ]),
    ];
    final next = _assign(samples, centroids);
    if (_same(next, result)) break;
    result = next;
  }
  return result;
}

List<int> _assign(List<Lab> samples, List<Lab> centroids) {
  final result = List.filled(54, -1);
  final quota = List.filled(6, 9);
  for (var face = 0; face < 6; face++) {
    result[face * 9 + 4] = face; // ô tâm định nghĩa mặt
    quota[face]--;
  }
  final pairs = [
    for (var i = 0; i < 54; i++)
      if (i % 9 != 4)
        for (var face = 0; face < 6; face++) (i, face, samples[i].colorDistance(centroids[face])),
  ]..sort((x, y) => x.$3.compareTo(y.$3));
  for (final (i, face, _) in pairs) {
    if (result[i] == -1 && quota[face] > 0) {
      result[i] = face;
      quota[face]--;
    }
  }
  return result;
}

Lab _mean(List<Lab> v) => Lab(
      v.fold(0.0, (s, x) => s + x.l) / v.length,
      v.fold(0.0, (s, x) => s + x.a) / v.length,
      v.fold(0.0, (s, x) => s + x.b) / v.length,
    );

bool _same(List<int> a, List<int> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Đoán nhanh từng ô theo tâm gần nhất (không cân bằng) — để xem trước khi đang quét.
int nearestCenter(Lab sample, List<Lab> centers) {
  var best = 0;
  for (var i = 1; i < centers.length; i++) {
    if (sample.colorDistance(centers[i]) < sample.colorDistance(centers[best])) best = i;
  }
  return best;
}
