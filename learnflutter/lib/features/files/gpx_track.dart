import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:xml/xml.dart';

/// A recorded way: its points as (latitude, longitude).
class GpxTrack {
  const GpxTrack(this.points);

  /// Throws [FormatException] when [content] is not a GPX file.
  factory GpxTrack.parse(String content) {
    final points = <(double, double)>[];
    for (final point in XmlDocument.parse(content).findAllElements('trkpt')) {
      final latitude = double.tryParse(point.getAttribute('lat') ?? '');
      final longitude = double.tryParse(point.getAttribute('lon') ?? '');
      if (latitude != null && longitude != null) points.add((latitude, longitude));
    }
    if (points.isEmpty) throw const FormatException('Không có điểm nào trong file GPX');
    return GpxTrack(points);
  }

  final List<(double, double)> points;

  double get kilometers {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += _distance(points[i - 1], points[i]);
    }
    return total;
  }

  static double _distance((double, double) from, (double, double) to) {
    const earthRadius = 6371.0;
    const radians = math.pi / 180;
    final across = math.sin((to.$1 - from.$1) * radians / 2);
    final along = math.sin((to.$2 - from.$2) * radians / 2);
    final a =
        across * across + math.cos(from.$1 * radians) * math.cos(to.$1 * radians) * along * along;
    return 2 * earthRadius * math.asin(math.sqrt(math.min(1, a)));
  }

  /// The way as seen from above, as large as fits into [size].
  Path pathIn(Size size) {
    // Going east, degrees get shorter the further from the equator.
    final stretch = math.cos(points.first.$1 * math.pi / 180);
    final flat = [for (final (lat, lon) in points) Offset(lon * stretch, -lat)];
    var bounds = Rect.fromPoints(flat.first, flat.first);
    for (final point in flat) {
      bounds = bounds.expandToInclude(Rect.fromPoints(point, point));
    }
    final scale = math.min(
      size.width / math.max(bounds.width, 1e-9),
      size.height / math.max(bounds.height, 1e-9),
    );
    Offset place(Offset point) => size.center(Offset.zero) + (point - bounds.center) * scale;
    final path = Path()..moveTo(place(flat.first).dx, place(flat.first).dy);
    for (final point in flat.skip(1)) {
      path.lineTo(place(point).dx, place(point).dy);
    }
    return path;
  }
}
