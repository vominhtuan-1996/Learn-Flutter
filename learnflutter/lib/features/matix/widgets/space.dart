import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

/// Axes follow Flutter: x right, y down, z away from the viewer.
/// The camera sits at (0, 0, -[cameraDistance]).
const double cameraDistance = 900;

/// Entry (3, 2) makes w grow with z, and dividing by w shrinks what is far away.
Matrix4 perspectiveMatrix([double strength = 1 / cameraDistance]) =>
    Matrix4.identity()..setEntry(3, 2, strength);

Offset projectPoint(Vector3 point, Offset center, [double distance = cameraDistance]) =>
    center + Offset(point.x, point.y) * (distance / (distance + point.z));

/// Whether a face looks at the camera. Faces that do not can be skipped.
bool facesCamera(Vector3 faceCenter, Vector3 normal, [double distance = cameraDistance]) =>
    normal.dot(faceCenter - Vector3(0, 0, -distance)) < 0;
