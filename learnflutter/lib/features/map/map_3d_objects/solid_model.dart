import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vector_math/vector_math_64.dart';

/// A model of flat-colored faces, in meters with y up, kept as a BSP tree.
///
/// A Canvas has no depth buffer, so faces must be drawn from back to front. The tree gives that
/// order exactly for any eye position; sorting faces by distance would let large ones (a lawn)
/// cover what stands on them.
class SolidModel {
  SolidModel._(this._root, this.min, this.max, this.triangleCount);

  /// Reads a binary glTF. Of materials only the base color counts: no textures, no skins.
  factory SolidModel.parse(Uint8List bytes) {
    final faces = _readGlb(bytes);
    final min = Vector3.all(double.infinity);
    final max = Vector3.all(double.negativeInfinity);
    for (final face in faces) {
      for (final point in face.points) {
        Vector3.min(min, point, min);
        Vector3.max(max, point, max);
      }
    }
    var count = 0;
    final root = _build(faces, math.Random(1), (triangles) => count += triangles);
    return SolidModel._(root, min, max, count);
  }

  static Future<SolidModel> load(String asset) async {
    final data = await rootBundle.load(asset);
    return compute(SolidModel.parse, data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
  }

  final _Node? _root;
  final Vector3 min;
  final Vector3 max;
  final int triangleCount;

  /// Calls [draw] with the faces that look towards [eye], the farthest first: nine coordinates and
  /// one color for each triangle.
  void visitBackToFront(Vector3 eye, void Function(Float64List points, int color) draw) =>
      _visit(_root, eye, draw);

  static void _visit(_Node? node, Vector3 eye, void Function(Float64List, int) draw) {
    if (node == null) return;
    final isInFront = node.normal.dot(eye) > node.distance;
    _visit(isInFront ? node.back : node.front, eye, draw);
    for (final (points, color) in isInFront ? node.facing : node.averse) {
      draw(points, color);
    }
    _visit(isInFront ? node.front : node.back, eye, draw);
  }
}

class _Face {
  _Face(this.points, this.normal, this.color);

  final List<Vector3> points;
  final Vector3 normal;
  final int color;
}

class _Node {
  _Node(this.normal, this.distance);

  final Vector3 normal;
  final double distance;

  /// Faces in the plane of this node, by the side they look to.
  final facing = <(Float64List, int)>[];
  final averse = <(Float64List, int)>[];
  _Node? front;
  _Node? back;
}

const _epsilon = 1e-4; // 0.1 mm

_Node? _build(List<_Face> faces, math.Random random, void Function(int) onTriangles) {
  if (faces.isEmpty) return null;

  // The plane of one of a few faces: the one that cuts least and divides best.
  late _Face splitter;
  var best = double.infinity;
  for (var i = 0; i < math.min(8, faces.length); i++) {
    final candidate = faces[random.nextInt(faces.length)];
    final distance = candidate.normal.dot(candidate.points.first);
    var front = 0, back = 0, cut = 0;
    for (var j = 0; j < faces.length; j += 1 + faces.length ~/ 200) {
      final (isFront, isBack) = _sides(faces[j], candidate.normal, distance);
      if (isFront && isBack) cut++;
      if (isFront) front++;
      if (isBack) back++;
    }
    final score = cut * 4.0 + (front - back).abs();
    if (score < best) {
      best = score;
      splitter = candidate;
    }
  }

  final node = _Node(splitter.normal, splitter.normal.dot(splitter.points.first));
  final front = <_Face>[];
  final back = <_Face>[];
  for (final face in faces) {
    final (isFront, isBack) = _sides(face, node.normal, node.distance);
    if (isFront && isBack) {
      front.add(_clip(face, node.normal, node.distance, 1));
      back.add(_clip(face, node.normal, node.distance, -1));
    } else if (isFront) {
      front.add(face);
    } else if (isBack) {
      back.add(face);
    } else {
      final list = face.normal.dot(node.normal) > 0 ? node.facing : node.averse;
      for (var i = 2; i < face.points.length; i++) {
        final triangle = Float64List(9);
        for (final (corner, point) in [face.points[0], face.points[i - 1], face.points[i]].indexed) {
          point.copyIntoArray(triangle, corner * 3);
        }
        list.add((triangle, face.color));
      }
      onTriangles(face.points.length - 2);
    }
  }
  node
    ..front = _build(front, random, onTriangles)
    ..back = _build(back, random, onTriangles);
  return node;
}

(bool front, bool back) _sides(_Face face, Vector3 normal, double distance) {
  var front = false, back = false;
  for (final point in face.points) {
    final side = normal.dot(point) - distance;
    if (side > _epsilon) front = true;
    if (side < -_epsilon) back = true;
  }
  return (front, back);
}

/// The part of [face] on the side of the plane that [sign] tells.
_Face _clip(_Face face, Vector3 normal, double distance, int sign) {
  final kept = <Vector3>[];
  for (var i = 0; i < face.points.length; i++) {
    final a = face.points[i];
    final b = face.points[(i + 1) % face.points.length];
    final sideA = (normal.dot(a) - distance) * sign;
    final sideB = (normal.dot(b) - distance) * sign;
    if (sideA >= -_epsilon) kept.add(a);
    if ((sideA > _epsilon && sideB < -_epsilon) || (sideA < -_epsilon && sideB > _epsilon)) {
      kept.add(a + (b - a) * (sideA / (sideA - sideB)));
    }
  }
  return _Face(kept, face.normal, face.color);
}

final _sun = Vector3(0.45, 0.8, 0.4).normalized();

List<_Face> _readGlb(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  if (bytes.length < 20 || data.getUint32(0, Endian.little) != 0x46546C67) {
    throw const FormatException('Not a .glb file');
  }
  final jsonLength = data.getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(Uint8List.sublistView(bytes, 20, 20 + jsonLength))) as Map;
  final binary = 20 + jsonLength + 8;

  /// Offset of element 0, distance between elements, and the accessor itself.
  (int, int, Map) locate(int index, int elementSize) {
    final accessor = json['accessors'][index] as Map;
    final view = json['bufferViews'][accessor['bufferView']] as Map;
    final offset = binary + (view['byteOffset'] ?? 0) + (accessor['byteOffset'] ?? 0) as int;
    return (offset, view['byteStride'] ?? elementSize, accessor);
  }

  List<Vector3> positions(int index) {
    final (offset, stride, accessor) = locate(index, 12);
    return [
      for (var i = 0; i < accessor['count']; i++)
        Vector3(
          data.getFloat32(offset + i * stride, Endian.little),
          data.getFloat32(offset + i * stride + 4, Endian.little),
          data.getFloat32(offset + i * stride + 8, Endian.little),
        ),
    ];
  }

  List<int> indices(int index) {
    final size = switch (json['accessors'][index]['componentType']) { 5121 => 1, 5123 => 2, _ => 4 };
    final (offset, stride, accessor) = locate(index, size);
    return [
      for (var i = 0; i < accessor['count']; i++)
        switch (size) {
          1 => data.getUint8(offset + i * stride),
          2 => data.getUint16(offset + i * stride, Endian.little),
          _ => data.getUint32(offset + i * stride, Endian.little),
        },
    ];
  }

  final faces = <_Face>[];

  void readMesh(Map mesh, Matrix4 transform) {
    for (final primitive in mesh['primitives'] as List) {
      if ((primitive['mode'] ?? 4) != 4) continue; // Triangles only.
      final material = primitive['material'] == null ? null : json['materials'][primitive['material']];
      final base = (material?['pbrMetallicRoughness']?['baseColorFactor'] as List?) ?? [1, 1, 1, 1];
      final points = [
        for (final p in positions(primitive['attributes']['POSITION'])) transform.transformed3(p),
      ];
      final order = primitive['indices'] == null
          ? List.generate(points.length, (i) => i)
          : indices(primitive['indices']);
      for (var i = 0; i + 2 < order.length; i += 3) {
        final (a, b, c) = (points[order[i]], points[order[i + 1]], points[order[i + 2]]);
        final normal = (b - a).cross(c - a);
        if (normal.length < 1e-9) continue;
        normal.normalize();
        final light = 0.6 + 0.4 * math.max(0.0, normal.dot(_sun));
        int channel(int i) => ((base[i] as num) * light * 255).round().clamp(0, 255);
        faces.add(_Face(
          [a, b, c],
          normal,
          0xFF000000 | channel(0) << 16 | channel(1) << 8 | channel(2),
        ));
      }
    }
  }

  void readNode(int index, Matrix4 parent) {
    final node = json['nodes'][index] as Map;
    List<double>? numbers(String key) =>
        (node[key] as List?)?.map((n) => (n as num).toDouble()).toList();
    final matrix = numbers('matrix');
    final rotation = numbers('rotation');
    final local = matrix != null
        ? Matrix4.fromList(matrix)
        : Matrix4.compose(
            Vector3.array(numbers('translation') ?? [0, 0, 0]),
            rotation == null ? Quaternion.identity() : Quaternion(rotation[0], rotation[1], rotation[2], rotation[3]),
            Vector3.array(numbers('scale') ?? [1, 1, 1]),
          );
    final transform = parent * local as Matrix4;
    if (node['mesh'] != null) readMesh(json['meshes'][node['mesh']], transform);
    for (final child in (node['children'] as List?) ?? const []) {
      readNode(child, transform);
    }
  }

  for (final root in json['scenes'][json['scene'] ?? 0]['nodes'] as List) {
    readNode(root, Matrix4.identity());
  }
  return faces;
}
