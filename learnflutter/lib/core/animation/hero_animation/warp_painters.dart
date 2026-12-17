import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Draws what is left of the old screen at [progress], 0 = untouched, 1 = gone.
abstract class WarpPainter extends CustomPainter {
  const WarpPainter({required this.screen, required this.center, required this.progress});

  final ui.Image screen;

  /// Where the effect starts, in logical pixels.
  final Offset center;
  final double progress;

  @override
  bool shouldRepaint(WarpPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.center != center;

  double farthestFrom(Offset point, Size size) => Offset(
        math.max(point.dx, size.width - point.dx),
        math.max(point.dy, size.height - point.dy),
      ).distance;

  /// Paints triangles textured with [screen]. [texture] is in logical pixels, like [positions].
  void drawMesh(
    Canvas canvas,
    Size size,
    Float32List positions,
    Float32List texture, [
    Int32List? colors,
  ]) {
    final vertices = ui.Vertices.raw(
      VertexMode.triangles,
      positions,
      textureCoordinates: texture,
      colors: colors,
    );
    final shader = ui.ImageShader(
      screen,
      TileMode.decal,
      TileMode.decal,
      Matrix4.diagonal3Values(size.width / screen.width, size.height / screen.height, 1).storage,
      filterQuality: FilterQuality.medium,
    );
    canvas.drawVertices(vertices, BlendMode.modulate, Paint()..shader = shader);
    vertices.dispose();
    shader.dispose();
  }
}

class ShaderWarpPainter extends WarpPainter {
  const ShaderWarpPainter({
    required this.program,
    required super.screen,
    required super.center,
    required super.progress,
  });

  final ui.FragmentProgram program;

  @override
  void paint(Canvas canvas, Size size) {
    // Same order as the uniforms declared in every .frag file.
    final shader = program.fragmentShader()
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, center.dx)
      ..setFloat(3, center.dy)
      ..setFloat(4, progress)
      ..setImageSampler(0, screen);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
  }
}

/// Cracks the screen around [center], then lets the shards tumble down in 3D.
class GlassWarpPainter extends WarpPainter {
  const GlassWarpPainter({
    required super.screen,
    required super.center,
    required super.progress,
  });

  static const int _spokes = 14;
  static const int _rings = 8;

  /// Share of the transition during which the glass is cracked but still holds.
  static const double _crackPhase = 0.16;
  static const double _ringDelay = 0.22;
  static const double _cameraDistance = 900;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(5);
    final reach = farthestFrom(center, size) * 1.15;

    // Jittered spider web. Rings get wider outwards, like a real impact.
    final web = [
      for (var ring = 0; ring <= _rings; ring++)
        [
          for (var spoke = 0; spoke < _spokes; spoke++)
            center +
                Offset.fromDirection(
                  2 * math.pi * (spoke + (random.nextDouble() - 0.5) * 0.6) / _spokes,
                  ring == 0
                      ? 0
                      : reach *
                          math.pow(ring / _rings, 1.7) *
                          (ring == _rings ? 1.1 : 0.85 + 0.3 * random.nextDouble()),
                ),
        ],
    ];

    final positions = <double>[];
    final texture = <double>[];
    final colors = <int>[];
    final edges = Path();

    for (var ring = 0; ring < _rings; ring++) {
      for (var spoke = 0; spoke < _spokes; spoke++) {
        final next = (spoke + 1) % _spokes;
        final corners = [
          web[ring][spoke],
          web[ring + 1][spoke],
          web[ring + 1][next],
          web[ring][next],
        ];
        final start = _crackPhase + _ringDelay * ring / _rings;
        final t = ((progress - start) / (1 - start)).clamp(0.0, 1.0);
        final shard = _Shard(corners: corners, random: random, impact: center, size: size);
        final moved = [for (final corner in corners) shard.project(corner, t, _cameraDistance)];

        // Tilted glass catches the light; everything is gone before the route settles.
        final glint = (0.72 + 0.28 * math.cos(shard.spinY * t * 2)).clamp(0.0, 1.0);
        final fade = 1 - Curves.easeIn.transform(((t - 0.6) / 0.4).clamp(0.0, 1.0));
        final color = Color.from(alpha: fade, red: glint, green: glint, blue: glint).toARGB32();
        for (final i in const [0, 1, 2, 0, 2, 3]) {
          positions.addAll([moved[i].dx, moved[i].dy]);
          texture.addAll([corners[i].dx, corners[i].dy]);
          colors.add(color);
        }
        if (fade > 0.3) edges.addPolygon(moved, true);
      }
    }

    drawMesh(
      canvas,
      size,
      Float32List.fromList(positions),
      Float32List.fromList(texture),
      Int32List.fromList(colors),
    );

    final crack = (progress / _crackPhase).clamp(0.0, 1.0);
    final settle = 1 - Curves.easeIn.transform(progress);
    canvas
      ..save()
      // Cracks race outwards from the impact before anything moves.
      ..clipPath(Path()
        ..addOval(Rect.fromCircle(center: center, radius: crack < 1 ? reach * crack : reach * 4)))
      ..drawPath(
        edges,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = Colors.black.withValues(alpha: 0.22 * settle),
      )
      ..drawPath(
        edges,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.9 * settle),
      )
      ..restore();
  }
}

class _Shard {
  _Shard({
    required List<Offset> corners,
    required math.Random random,
    required Offset impact,
    required this.size,
  })  : middle = corners.reduce((a, b) => a + b) / 4,
        spinX = (random.nextDouble() - 0.5) * 7,
        spinY = (random.nextDouble() - 0.5) * 7,
        approach = 120 + random.nextDouble() * 380 {
    final away = middle - impact;
    final direction = away.distance == 0 ? const Offset(0, -1) : away / away.distance;
    push = direction * (60 + random.nextDouble() * 160) + const Offset(0, -90);
  }

  final Size size;
  final Offset middle;
  final double spinX;
  final double spinY;

  /// How far it flies towards the viewer.
  final double approach;
  late final Offset push;

  Offset project(Offset corner, double t, double cameraDistance) {
    final local = corner - middle;
    final ax = spinX * t;
    final ay = spinY * t;
    final x = local.dx * math.cos(ay) + local.dy * math.sin(ax) * math.sin(ay);
    final y = local.dy * math.cos(ax);
    final z = local.dy * math.sin(ax) * math.cos(ay) - local.dx * math.sin(ay) + approach * t;
    final zoom = cameraDistance / math.max(cameraDistance - z, 200);
    final fall = Offset(0, size.height * 1.3 * t * t);
    return middle + push * t + fall + Offset(x, y) * zoom;
  }
}

/// Crumbles the screen into specks that drift off on the wind, starting at [center].
class DustWarpPainter extends WarpPainter {
  const DustWarpPainter({
    required super.screen,
    required super.center,
    required super.progress,
  });

  static const double _minSpeck = 6;

  /// Keeps the per-frame cost flat on large screens.
  static const int _maxSpecks = 7000;
  static const double _lifetime = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final speck = math.max(_minSpeck, math.sqrt(size.width * size.height / _maxSpecks));
    final columns = (size.width / speck).ceil();
    final rows = (size.height / speck).ceil();
    final reach = farthestFrom(center, size);
    final random = math.Random(11);
    final positions = Float32List(columns * rows * 12);
    final texture = Float32List(columns * rows * 12);
    var count = 0;

    void quad(Float32List list, double left, double top, double side) {
      final right = left + side;
      final bottom = top + side;
      list
        ..[count] = left
        ..[count + 1] = top
        ..[count + 2] = right
        ..[count + 3] = top
        ..[count + 4] = left
        ..[count + 5] = bottom
        ..[count + 6] = right
        ..[count + 7] = top
        ..[count + 8] = right
        ..[count + 9] = bottom
        ..[count + 10] = left
        ..[count + 11] = bottom;
    }

    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        // Always drawn from the generator, so a speck keeps its values in every frame.
        final a = random.nextDouble();
        final b = random.nextDouble();
        final left = column * speck;
        final top = row * speck;
        final distance = (Offset(left, top) - center).distance / reach;
        final start = (1 - _lifetime) * (0.75 * distance + 0.25 * a).clamp(0.0, 1.0);
        final t = ((progress - start) / _lifetime).clamp(0.0, 1.0);
        if (t >= 1) continue;

        final drift = t * t;
        final sway = math.sin(t * 7 + b * 2 * math.pi) * 16 * t;
        final side = speck * (1 - drift);
        quad(
          positions,
          left + (70 + 190 * b) * drift + sway + (speck - side) / 2,
          top - (50 + 210 * a) * drift + sway * 0.6 + (speck - side) / 2,
          side,
        );
        quad(texture, left, top, speck);
        count += 12;
      }
    }
    if (count == 0) return;
    drawMesh(
      canvas,
      size,
      Float32List.sublistView(positions, 0, count),
      Float32List.sublistView(texture, 0, count),
    );
  }
}
