import 'dart:math';

import 'package:flutter/material.dart';
import 'package:learnflutter/features/cinema_booking/cinema_hall.dart';

/// Small 3D math on records; x right, y up, z from screen towards audience.
typedef V3 = ({double x, double y, double z});

V3 _v(double x, double y, double z) => (x: x, y: y, z: z);
V3 _sub(V3 a, V3 b) => (x: a.x - b.x, y: a.y - b.y, z: a.z - b.z);
V3 _lerp(V3 a, V3 b, double t) => (
      x: a.x + (b.x - a.x) * t,
      y: a.y + (b.y - a.y) * t,
      z: a.z + (b.z - a.z) * t
    );
double _dot(V3 a, V3 b) => a.x * b.x + a.y * b.y + a.z * b.z;
V3 _cross(V3 a, V3 b) => (
      x: a.y * b.z - a.z * b.y,
      y: a.z * b.x - a.x * b.z,
      z: a.x * b.y - a.y * b.x
    );
V3 _norm(V3 a) {
  final l = sqrt(_dot(a, a));
  return (x: a.x / l, y: a.y / l, z: a.z / l);
}

const _wallX = 6.5;
const _ceiling = 8.0;
const _background = Color(0xFF07070C);
const _seatedEye = 1.15;

double _floorOf(int row) => Hall.eyeHeightOf(row) - _seatedEye;
double get _backZ => Hall.distanceOf(Hall.rows - 1) + 1.2;

class _Poly {
  const _Poly(this.points, this.color);
  final List<V3> points;
  final Color color;
}

class _Head {
  const _Head(this.center, this.radius);
  final V3 center;
  final double radius;
}

/// The whole hall as world-space polygons; rebuilt only when seats change.
class _Scene {
  _Scene(
      {required Set<Seat> booked,
      required Set<Seat> selected,
      required Seat focus}) {
    final s = Hall.screenWidth / 2, top = Hall.screenBottom + Hall.screenHeight;
    // Screen wall, side walls, front floor.
    polys.add(_Poly([
      _v(-_wallX, 0, 0),
      _v(_wallX, 0, 0),
      _v(_wallX, _ceiling, 0),
      _v(-_wallX, _ceiling, 0)
    ], const Color(0xFF15131F)));
    for (final x in [-_wallX, _wallX]) {
      polys.add(_Poly([
        _v(x, 0, 0),
        _v(x, 0, _backZ),
        _v(x, _ceiling, _backZ),
        _v(x, _ceiling, 0)
      ], const Color(0xFF1C1828)));
    }
    final firstEdge = Hall.firstRowDistance - Hall.rowPitch / 2;
    polys.add(_Poly([
      _v(-_wallX, 0, 0),
      _v(_wallX, 0, 0),
      _v(_wallX, 0, firstEdge),
      _v(-_wallX, 0, firstEdge)
    ], const Color(0xFF2A1E2E)));

    // Stadium steps: tread + riser per row.
    for (var r = 0; r < Hall.rows; r++) {
      final y = _floorOf(r), prev = r == 0 ? 0.0 : _floorOf(r - 1);
      final z0 = Hall.distanceOf(r) - Hall.rowPitch / 2,
          z1 = Hall.distanceOf(r) + Hall.rowPitch / 2;
      polys.add(_Poly([
        _v(-_wallX, prev, z0),
        _v(_wallX, prev, z0),
        _v(_wallX, y, z0),
        _v(-_wallX, y, z0)
      ], const Color(0xFF3B2733)));
      polys.add(_Poly([
        _v(-_wallX, y, z0),
        _v(_wallX, y, z0),
        _v(_wallX, y, z1),
        _v(-_wallX, y, z1)
      ], const Color(0xFF4A2F3D)));
    }

    // Seats: cushion, backrest, top cap. Backrest is on the far side from the screen.
    for (final seat in hallSeats) {
      final color = seat == focus
          ? const Color(0xFF22D3EE)
          : selected.contains(seat)
              ? const Color(0xFF3B82F6)
              : booked.contains(seat)
                  ? const Color(0xFF4B4B57)
                  : switch (seat.type) {
                      SeatType.standard => const Color(0xFF9F1239),
                      SeatType.vip => const Color(0xFFB45309),
                      SeatType.couple => const Color(0xFFBE185D),
                    };
      final half = (seat.span * Hall.seatPitch - 0.08) / 2;
      final x0 = seat.x - half, x1 = seat.x + half;
      final y = _floorOf(seat.row), z = seat.distance;
      polys.add(_Poly([
        _v(x0, y + 0.45, z - 0.25),
        _v(x1, y + 0.45, z - 0.25),
        _v(x1, y + 0.45, z + 0.25),
        _v(x0, y + 0.45, z + 0.25)
      ], color));
      polys.add(_Poly([
        _v(x0, y + 0.45, z + 0.3),
        _v(x1, y + 0.45, z + 0.3),
        _v(x1, y + 1.05, z + 0.38),
        _v(x0, y + 1.05, z + 0.38)
      ], Color.lerp(color, Colors.black, 0.25)!));
      polys.add(_Poly([
        _v(x0, y + 1.05, z + 0.38),
        _v(x1, y + 1.05, z + 0.38),
        _v(x1, y + 1.05, z + 0.48),
        _v(x0, y + 1.05, z + 0.48)
      ], Color.lerp(color, Colors.white, 0.15)!));

      // Audience in sold seats.
      if (booked.contains(seat)) {
        final xs = seat.span == 2 ? [seat.x - 0.28, seat.x + 0.28] : [seat.x];
        for (final px in xs) {
          final eye = y + _seatedEye;
          polys.add(_Poly([
            _v(px - 0.22, y + 0.5, z + 0.1),
            _v(px + 0.22, y + 0.5, z + 0.1),
            _v(px + 0.2, eye - 0.1, z + 0.12),
            _v(px - 0.2, eye - 0.1, z + 0.12)
          ], const Color(0xFF0C0C12)));
          heads.add(_Head(_v(px, eye + 0.05, z + 0.08), 0.11));
        }
      }
    }

    screen = [
      _v(-s, top, 0.02),
      _v(s, top, 0.02),
      _v(s, Hall.screenBottom, 0.02),
      _v(-s, Hall.screenBottom, 0.02)
    ];
    // Projector beam: from the booth to each screen edge.
    final booth = _v(0, _ceiling - 1.2, _backZ);
    for (var i = 0; i < 4; i++) {
      beams.add(_Poly(
          [booth, screen[i], screen[(i + 1) % 4]], const Color(0x0DFFFFFF)));
    }
  }

  final List<_Poly> polys = [];
  final List<_Head> heads = [];
  final List<_Poly> beams = [];
  late final List<V3> screen;
}

class _Camera {
  _Camera(this.eye, V3 target, double yaw, double pitch, Size size) {
    var dir = _sub(target, eye);
    // Look-around: rotate the view direction by yaw (around Y) and pitch.
    dir = _v(dir.x * cos(yaw) - dir.z * sin(yaw), dir.y,
        dir.x * sin(yaw) + dir.z * cos(yaw));
    final flat = sqrt(dir.x * dir.x + dir.z * dir.z);
    final angle = atan2(dir.y, flat) + pitch;
    final len = sqrt(_dot(dir, dir));
    dir = _v(dir.x / flat * cos(angle) * len, sin(angle) * len,
        dir.z / flat * cos(angle) * len);
    forward = _norm(dir);
    right = _norm(_cross(forward, _v(0, 1, 0)));
    up = _cross(right, forward);
    focal = size.width / 2 / tan(fov / 2);
    center = size.center(Offset.zero);
  }

  static const fov = 78 * pi / 180;
  static const near = 0.08;
  final V3 eye;
  late final V3 forward, right, up;
  late final double focal;
  late final Offset center;

  double depth(V3 p) => _dot(_sub(p, eye), forward);

  Offset project(V3 p) {
    final v = _sub(p, eye);
    final d = _dot(v, forward);
    return center +
        Offset(focal * _dot(v, right) / d, -focal * _dot(v, up) / d);
  }
}

class _HallPainter extends CustomPainter {
  _HallPainter(
      {required this.scene,
      required this.eye,
      required this.target,
      required this.yaw,
      required this.pitch});

  final _Scene scene;
  final V3 eye, target;
  final double yaw, pitch;

  Color _fog(Color c, double depth) =>
      Color.lerp(c, _background, (depth / 28).clamp(0.0, 0.55))!;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = _background);
    final cam = _Camera(eye, target, yaw, pitch, size);

    final items = <(double, VoidCallback)>[];
    void addPoly(_Poly poly) {
      var sum = 0.0;
      for (final p in poly.points) {
        final d = cam.depth(p);
        if (d < _Camera.near) return; // crude near-plane cull
        sum += d;
      }
      final depth = sum / poly.points.length;
      items.add((
        depth,
        () {
          final path = Path()
            ..addPolygon(poly.points.map(cam.project).toList(), true);
          canvas.drawPath(path, Paint()..color = _fog(poly.color, depth));
        }
      ));
    }

    for (final poly in scene.polys) {
      addPoly(poly);
    }
    for (final head in scene.heads) {
      final d = cam.depth(head.center);
      if (d < _Camera.near) continue;
      items.add((
        d,
        () => canvas.drawCircle(
            cam.project(head.center),
            cam.focal * head.radius / d,
            Paint()..color = const Color(0xFF050508)),
      ));
    }
    if (scene.screen.every((p) => cam.depth(p) > _Camera.near)) {
      final quad = Path()
        ..addPolygon(scene.screen.map(cam.project).toList(), true);
      final bounds = quad.getBounds();
      items.add((
        // Just in front of the wall it hangs on (polys[0]).
        scene.polys.first.points.map(cam.depth).reduce((a, b) => a + b) / 4 -
            1e-3,
        () {
          canvas.drawPath(
              quad,
              Paint()
                ..color = const Color(0x664F8BFF)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30));
          canvas.save();
          canvas.clipPath(quad);
          canvas.drawRect(
              bounds,
              Paint()
                ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF60A5FA),
                    Color(0xFFF472B6),
                    Color(0xFFFBBF24)
                  ],
                ).createShader(bounds));
          canvas.drawCircle(bounds.center.translate(0, bounds.height * 0.08),
              bounds.height * 0.18, Paint()..color = const Color(0xFFFFF7D6));
          canvas.drawRect(
              Rect.fromLTRB(bounds.left, bounds.top + bounds.height * 0.72,
                  bounds.right, bounds.bottom),
              Paint()..color = const Color(0xFF312E81));
          canvas.restore();
        }
      ));
    }

    items
        .sort((a, b) => b.$1.compareTo(a.$1)); // painter's algorithm: far first
    for (final item in items) {
      item.$2();
    }
    for (final beam in scene.beams) {
      if (beam.points.any((p) => cam.depth(p) < _Camera.near)) continue;
      canvas.drawPath(
        Path()..addPolygon(beam.points.map(cam.project).toList(), true),
        Paint()
          ..color = beam.color
          ..blendMode = BlendMode.plus,
      );
    }
  }

  @override
  bool shouldRepaint(_HallPainter old) =>
      old.eye != eye ||
      old.target != target ||
      old.yaw != yaw ||
      old.pitch != pitch ||
      old.scene != scene;
}

/// Full 3D hall that flies the camera from the back of the room into
/// [seat]'s eye position, looking at the screen. Drag to look around.
class Cinema3DView extends StatefulWidget {
  const Cinema3DView(
      {super.key,
      required this.seat,
      required this.booked,
      required this.selected});

  final Seat seat;
  final Set<Seat> booked;
  final Set<Seat> selected;

  @override
  State<Cinema3DView> createState() => _Cinema3DViewState();
}

class _Cinema3DViewState extends State<Cinema3DView>
    with SingleTickerProviderStateMixin {
  static const _maxYaw = 0.9, _maxPitch = 0.5;
  late final AnimationController _fly = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..forward();
  late final Animation<double> _t =
      CurvedAnimation(parent: _fly, curve: Curves.easeInOutCubic);
  late _Scene _scene = _build();
  double _yaw = 0, _pitch = 0;

  _Scene _build() => _Scene(
      booked: widget.booked, selected: widget.selected, focus: widget.seat);

  @override
  void didUpdateWidget(Cinema3DView old) {
    super.didUpdateWidget(old);
    _scene = _build();
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seat = widget.seat;
    final start = _v(seat.x * 0.3, _ceiling - 1.0, _backZ - 0.3);
    final end = _v(seat.x, seat.eyeHeight, seat.distance);
    const screenCenter = (x: 0.0, y: Hall.screenCenterY, z: 0.0);
    final overview = _v(seat.x * 0.6, _floorOf(seat.row) + 0.5, seat.distance);

    return GestureDetector(
      onPanUpdate: (d) => setState(() {
        _yaw = (_yaw - d.delta.dx * 0.005).clamp(-_maxYaw, _maxYaw);
        _pitch = (_pitch + d.delta.dy * 0.004).clamp(-_maxPitch, _maxPitch);
      }),
      onDoubleTap: () => setState(() => _yaw = _pitch = 0),
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, _) {
          final t = _t.value;
          // Look at the chosen seat first, then turn towards the screen.
          final lookT =
              Curves.easeInOut.transform(((t - 0.35) / 0.65).clamp(0.0, 1.0));
          return CustomPaint(
            size: Size.infinite,
            painter: _HallPainter(
              scene: _scene,
              eye: _lerp(start, end, t),
              target: _lerp(overview, screenCenter, lookT),
              yaw: _yaw,
              pitch: _pitch,
            ),
          );
        },
      ),
    );
  }
}
