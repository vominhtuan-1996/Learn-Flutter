import 'dart:math' as math;
import 'dart:ui';

import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Where Google Maps draws a point of the world, height included.
///
/// Positions are logical pixels east, north and up of the camera target. The camera looks at the
/// target from [eyeDistance] away. Google does not publish that number: [solveEyeDistance] gets it
/// from one point that the map itself has projected.
class MapProjection {
  MapProjection(this.camera, this.size, this.eyeDistance)
      : _sinTilt = math.sin(camera.tilt * _degree),
        _cosTilt = math.cos(camera.tilt * _degree),
        _sinBearing = math.sin(camera.bearing * _degree),
        _cosBearing = math.cos(camera.bearing * _degree);

  static const _degree = math.pi / 180;

  final CameraPosition camera;
  final Size size;
  final double eyeDistance;
  final double _sinTilt, _cosTilt, _sinBearing, _cosBearing;

  double get _worldSize => 256 * math.pow(2, camera.zoom).toDouble();

  /// Logical pixels for one meter on the ground at [latitude].
  double pixelsPerMeter(double latitude) =>
      _worldSize / (2 * math.pi * 6378137 * math.cos(latitude * _degree));

  static Offset _mercator(LatLng point) {
    final sin = math.sin(point.latitude * _degree);
    return Offset(point.longitude / 360, math.log((1 + sin) / (1 - sin)) / (4 * math.pi));
  }

  /// Pixels east (dx) and north (dy) of the camera target.
  Offset groundOffset(LatLng point) {
    final delta = _mercator(point) - _mercator(camera.target);
    // The short way round, across the 180th meridian if need be.
    return Offset(delta.dx - delta.dx.roundToDouble(), delta.dy) * _worldSize;
  }

  /// The point that lies [pixels] ahead of the camera target, up on the screen.
  LatLng ahead(double pixels) {
    final target = _mercator(camera.target);
    final x = target.dx + pixels * _sinBearing / _worldSize;
    final y = target.dy + pixels * _cosBearing / _worldSize;
    final latitude = 2 * math.atan(math.exp(y * 2 * math.pi)) - math.pi / 2;
    return LatLng(latitude / _degree, x * 360);
  }

  /// Null for what is behind the camera.
  Offset? project(double east, double north, double up) {
    final right = east * _cosBearing - north * _sinBearing;
    final ahead = east * _sinBearing + north * _cosBearing;
    final depth = eyeDistance + ahead * _sinTilt - up * _cosTilt;
    if (depth < eyeDistance * 0.05) return null;
    final scale = eyeDistance / depth;
    return Offset(
      size.width / 2 + right * scale,
      size.height / 2 - (ahead * _cosTilt + up * _sinTilt) * scale,
    );
  }

  ({double east, double north, double up}) get eye => (
        east: -eyeDistance * _sinTilt * _sinBearing,
        north: -eyeDistance * _sinTilt * _cosBearing,
        up: eyeDistance * _cosTilt,
      );

  /// The eye distance for which the ground point [pixelsAhead] of the target appears
  /// [pixelsAbove] the center of the screen. Null if this view cannot tell: it needs some tilt.
  double? solveEyeDistance({required double pixelsAhead, required double pixelsAbove}) {
    final shortening = pixelsAhead * _cosTilt - pixelsAbove;
    if (camera.tilt < 20 || pixelsAbove <= 0 || shortening < 1) return null;
    return pixelsAbove * pixelsAhead * _sinTilt / shortening;
  }
}
