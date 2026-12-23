import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:learnflutter/features/map/map_3d_objects/map_projection.dart';
import 'package:learnflutter/features/map/map_3d_objects/solid_model.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

class MapObject {
  MapObject({required this.model, required this.position, this.heading = 0, this.scale = 1});

  final SolidModel model;
  final LatLng position;

  /// Degrees clockwise from north.
  double heading;
  double scale;

  /// Turns coordinates of the model (meters, y up, -z north) into those of [projection].
  Offset? Function(double x, double y, double z) placedIn(MapProjection projection) {
    final ground = projection.groundOffset(position);
    final unit = projection.pixelsPerMeter(position.latitude) * scale;
    final cos = math.cos(heading * math.pi / 180) * unit;
    final sin = math.sin(heading * math.pi / 180) * unit;
    return (x, y, z) => projection.project(
          ground.dx + x * cos - z * sin,
          ground.dy - x * sin - z * cos,
          y * unit,
        );
  }

  Vector3 _eyeIn(MapProjection projection) {
    final ground = projection.groundOffset(position);
    final unit = projection.pixelsPerMeter(position.latitude) * scale;
    final eye = projection.eye;
    final east = (eye.east - ground.dx) / unit;
    final north = (eye.north - ground.dy) / unit;
    final cos = math.cos(heading * math.pi / 180);
    final sin = math.sin(heading * math.pi / 180);
    return Vector3(east * cos - north * sin, eye.up / unit, -east * sin - north * cos);
  }

  /// The box around the model on the screen, or null if part of it is behind the camera.
  Rect? boundsIn(MapProjection projection) {
    final place = placedIn(projection);
    Rect? bounds;
    for (final x in [model.min.x, model.max.x]) {
      for (final y in [model.min.y, model.max.y]) {
        for (final z in [model.min.z, model.max.z]) {
          final point = place(x, y, z);
          if (point == null) return null;
          final spot = Rect.fromCircle(center: point, radius: 0);
          bounds = bounds?.expandToInclude(spot) ?? spot;
        }
      }
    }
    return bounds;
  }
}

class MapObjectsPainter extends CustomPainter {
  MapObjectsPainter({
    required this.camera,
    required this.objects,
    required this.eyeDistance,
    this.selected,
  }) : super(repaint: camera);

  final ValueNotifier<CameraPosition> camera;
  final List<MapObject> objects;
  final double eyeDistance;
  final MapObject? selected;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final projection = MapProjection(camera.value, size, eyeDistance);
    final eyes = {for (final object in objects) object: object._eyeIn(projection)};
    // Far ones first. ponytail: objects that overlap on the ground may cover each other wrongly.
    double distance(MapObject o) => eyes[o]!.length * o.scale;
    final ordered = [...objects]..sort((a, b) => distance(b).compareTo(distance(a)));
    for (final object in ordered) {
      final bounds = object.boundsIn(projection);
      if (bounds == null || !bounds.overlaps(Offset.zero & size)) continue;
      if (object == selected) _paintFootprint(canvas, object, projection);
      _paintModel(canvas, object, eyes[object]!, projection);
    }
  }

  void _paintModel(Canvas canvas, MapObject object, Vector3 eye, MapProjection projection) {
    final place = object.placedIn(projection);
    final points = Float32List(object.model.triangleCount * 6);
    final colors = Int32List(object.model.triangleCount * 3);
    var count = 0;
    object.model.visitBackToFront(eye, (triangle, color) {
      for (var i = 0; i < 3; i++) {
        final point = place(triangle[i * 3], triangle[i * 3 + 1], triangle[i * 3 + 2])!;
        points[(count + i) * 2] = point.dx;
        points[(count + i) * 2 + 1] = point.dy;
        colors[count + i] = color;
      }
      count += 3;
    });
    final vertices = ui.Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(points, 0, count * 2),
      colors: Int32List.sublistView(colors, 0, count),
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }

  void _paintFootprint(Canvas canvas, MapObject object, MapProjection projection) {
    final place = object.placedIn(projection);
    final (min, max) = (object.model.min, object.model.max);
    canvas.drawPath(
      Path()
        ..addPolygon([
          for (final (x, z) in [(min.x, min.z), (max.x, min.z), (max.x, max.z), (min.x, max.z)])
            place(x, 0, z)!,
        ], true),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.orange,
    );
  }

  @override
  bool shouldRepaint(MapObjectsPainter oldDelegate) => true;
}
