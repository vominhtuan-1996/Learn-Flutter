import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color, Offset;

import 'package:opencv_dart/opencv_dart.dart' as cv;

import 'color_classifier.dart';

/// Cạnh ảnh mặt phẳng sau khi nắn phối cảnh.
const flatSize = 300;

/// Chỉ lấy màu ở 44% giữa mỗi ô (tránh viền nhựa đen và bóng cạnh).
const _cellInner = 0.44;

/// Ảnh đã giải mã + thu nhỏ, giữ Mat để nắn nhiều lần khi người dùng kéo góc.
class PreparedPhoto {
  PreparedPhoto._(this.mat, this.displayJpg);
  final cv.Mat mat;

  /// JPEG của chính [mat] để hiển thị: toạ độ góc trên màn khớp đúng điểm ảnh của Mat.
  final Uint8List displayJpg;
  int get width => mat.cols;
  int get height => mat.rows;

  void dispose() => mat.dispose();
}

/// Giải mã ảnh chụp, xoay về dọc nếu cần, thu nhỏ cạnh dài về ~1200 px.
PreparedPhoto preparePhoto(Uint8List bytes) {
  var mat = cv.imdecode(bytes, cv.IMREAD_COLOR);
  if (mat.isEmpty) throw StateError('Không đọc được ảnh');
  // Máy chụp dọc nhưng ảnh không mang hướng EXIF -> ảnh nằm ngang: xoay về dọc.
  if (mat.cols > mat.rows) {
    final r = cv.rotate(mat, cv.ROTATE_90_CLOCKWISE);
    mat.dispose();
    mat = r;
  }
  final scale = 1200 / math.max(mat.cols, mat.rows);
  if (scale < 1) {
    final r = cv.resize(mat, ((mat.cols * scale).round(), (mat.rows * scale).round()), interpolation: cv.INTER_AREA);
    mat.dispose();
    mat = r;
  }
  final (ok, jpg) = cv.imencode('.jpg', mat);
  if (!ok) throw StateError('Không mã hoá được ảnh');
  return PreparedPhoto._(mat, jpg);
}

/// Dò tứ giác của mặt Rubik: Canny -> giãn để các ô dính thành một khối -> contour lớn nhất
/// xấp xỉ được bằng 4 đỉnh. Trả null nếu không thấy (người dùng tự kéo khung).
List<Offset>? detectFaceQuad(cv.Mat bgr) {
  final gray = cv.cvtColor(bgr, cv.COLOR_BGR2GRAY);
  final blur = cv.gaussianBlur(gray, (5, 5), 0);
  final edges = cv.canny(blur, 30, 90);
  final kernel = cv.getStructuringElement(cv.MORPH_RECT, (9, 9));
  final dilated = cv.dilate(edges, kernel);
  final (contours, hierarchy) = cv.findContours(dilated, cv.RETR_EXTERNAL, cv.CHAIN_APPROX_SIMPLE);
  try {
    final minArea = bgr.cols * bgr.rows * 0.08;
    List<Offset>? best;
    var bestArea = 0.0;
    for (final c in contours) {
      final area = cv.contourArea(c);
      if (area < minArea || area <= bestArea) continue;
      final approx = cv.approxPolyDP(c, 0.04 * cv.arcLength(c, true), true);
      if (approx.length == 4) {
        final pts = [for (final p in approx) Offset(p.x.toDouble(), p.y.toDouble())];
        // Mặt Rubik gần vuông: bỏ hình quá dẹt.
        final r = boundingAspect(pts);
        if (r > 0.6 && r < 1.65) {
          best = orderCorners(pts);
          bestArea = area;
        }
      }
      approx.dispose();
    }
    return best;
  } finally {
    for (final m in [gray, blur, edges, kernel, dilated]) {
      m.dispose();
    }
    contours.dispose();
    hierarchy.dispose();
  }
}

/// Mặt phẳng sau khi nắn: ảnh PNG vuông + màu 9 ô (Lab để phân loại, Color để hiển thị).
class FlatFace {
  const FlatFace(this.png, this.cells);
  final Uint8List png;
  final List<(Lab, Color)> cells;
}

/// Nắn tứ giác [corners] (TL, TR, BR, BL theo toạ độ ảnh) thành hình vuông rồi lấy màu từng ô.
FlatFace flattenFace(cv.Mat bgr, List<Offset> corners) {
  final src = cv.VecPoint.generate(4, (i) => cv.Point(corners[i].dx.round(), corners[i].dy.round()));
  const s = flatSize - 1;
  final dst = cv.VecPoint.generate(4, (i) => [cv.Point(0, 0), cv.Point(s, 0), cv.Point(s, s), cv.Point(0, s)][i]);
  final m = cv.getPerspectiveTransform(src, dst);
  final flat = cv.warpPerspective(bgr, m, (flatSize, flatSize));
  try {
    final cells = <(Lab, Color)>[];
    final cell = flatSize / 3;
    final inner = cell * _cellInner;
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        final rect = cv.Rect(
          (c * cell + (cell - inner) / 2).round(),
          (r * cell + (cell - inner) / 2).round(),
          inner.round(),
          inner.round(),
        );
        final roi = flat.region(rect);
        // Lọc trung vị trước khi lấy trung bình: bỏ điểm loá / vết bẩn trên ô.
        final med = cv.medianBlur(roi, 5);
        final mean = cv.mean(med);
        med.dispose();
        roi.dispose();
        final b = mean.val1.round().clamp(0, 255),
            g = mean.val2.round().clamp(0, 255),
            rr = mean.val3.round().clamp(0, 255);
        cells.add((Lab.fromRgb(rr, g, b), Color.fromARGB(255, rr, g, b)));
      }
    }
    final (ok, png) = cv.imencode('.png', flat);
    if (!ok) throw StateError('Không mã hoá được mặt phẳng');
    return FlatFace(png, cells);
  } finally {
    for (final x in [m, flat]) {
      x.dispose();
    }
    src.dispose();
    dst.dispose();
  }
}

/// Sắp 4 điểm theo TL, TR, BR, BL: TL có x+y nhỏ nhất, BR lớn nhất; TR có y−x nhỏ nhất.
List<Offset> orderCorners(List<Offset> pts) {
  final bySum = [...pts]..sort((a, b) => (a.dx + a.dy).compareTo(b.dx + b.dy));
  final byDiff = [...pts]..sort((a, b) => (a.dy - a.dx).compareTo(b.dy - b.dx));
  return [bySum.first, byDiff.first, bySum.last, byDiff.last];
}

double boundingAspect(List<Offset> pts) {
  final xs = pts.map((p) => p.dx), ys = pts.map((p) => p.dy);
  final w = xs.reduce(math.max) - xs.reduce(math.min), h = ys.reduce(math.max) - ys.reduce(math.min);
  return h == 0 ? 0 : w / h;
}

/// Điểm trong tứ giác theo toạ độ (u, v) ∈ [0,1]² — nội suy song tuyến, dùng vẽ lưới 3×3 đi theo khung.
Offset quadPoint(List<Offset> q, double u, double v) {
  final top = Offset.lerp(q[0], q[1], u)!, bottom = Offset.lerp(q[3], q[2], u)!;
  return Offset.lerp(top, bottom, v)!;
}
