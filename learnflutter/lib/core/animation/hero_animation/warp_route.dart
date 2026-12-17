import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Full-screen effects drawn by a fragment shader over a picture of the old screen.
enum WarpEffect {
  blackHole('shaders/black_hole.frag'),
  burn('shaders/burn.frag'),
  water('shaders/water_ripple.frag');

  const WarpEffect(this.asset);

  final String asset;
}

/// Shows the new page at once and lets [program] eat away [screen], a picture of the old one.
/// On pop the same effect runs backwards, so the old screen puts itself together again.
class WarpRoute extends PageRouteBuilder<void> {
  WarpRoute({
    required WidgetBuilder builder,
    required this.program,
    required this.screen,
    required this.screenSize,
    required Offset Function(BuildContext context, double t) centerAt,
    required Duration duration,
  }) : super(
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: (context, animation, _, child) {
            // The picture no longer fits, e.g. the device was rotated.
            if (MediaQuery.sizeOf(context) != screenSize) {
              return FadeTransition(opacity: animation, child: child);
            }
            return AnimatedBuilder(
              animation: animation,
              builder: (context, child) => CustomPaint(
                foregroundPainter: animation.isCompleted
                    ? null
                    : _WarpPainter(
                        program: program,
                        screen: screen,
                        center: centerAt(context, _easeLikeHero(animation)),
                        progress: animation.value,
                      ),
                child: child,
              ),
              child: child,
            );
          },
        );

  /// A Hero flies on this curve, flipped on the way back.
  static double _easeLikeHero(Animation<double> animation) {
    const curve = Curves.fastOutSlowIn;
    return (animation.status == AnimationStatus.reverse ? curve.flipped : curve)
        .transform(animation.value);
  }

  final ui.FragmentProgram program;

  /// Owned by this route.
  final ui.Image screen;
  final Size screenSize;

  @override
  void dispose() {
    screen.dispose();
    super.dispose();
  }
}

class _WarpPainter extends CustomPainter {
  const _WarpPainter({
    required this.program,
    required this.screen,
    required this.center,
    required this.progress,
  });

  final ui.FragmentProgram program;
  final ui.Image screen;
  final Offset center;
  final double progress;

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

  @override
  bool shouldRepaint(_WarpPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.center != center;
}

/// Pours the new page out of [origin] like a genie, and sucks it back in on pop.
class GenieRoute extends PageRouteBuilder<void> {
  GenieRoute({
    required WidgetBuilder builder,
    required Rect origin,
    required Duration duration,
  }) : super(
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: (_, animation, __, child) =>
              _GenieTransition(animation: animation, origin: origin, child: child),
        );
}

class _GenieTransition extends StatefulWidget {
  const _GenieTransition({required this.animation, required this.origin, required this.child});

  final Animation<double> animation;
  final Rect origin;
  final Widget child;

  @override
  State<_GenieTransition> createState() => _GenieTransitionState();
}

class _GenieTransitionState extends State<_GenieTransition> {
  final _snapshot = SnapshotController(allowSnapshotting: true);
  late final _painter = _GeniePainter(animation: widget.animation, origin: widget.origin);

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
    _onStatus(widget.animation.status);
  }

  /// The live page only comes back at rest; a frozen picture cannot be used.
  void _onStatus(AnimationStatus status) => _snapshot.allowSnapshotting = !status.isCompleted;

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    _painter.dispose();
    _snapshot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SnapshotWidget(
        controller: _snapshot,
        mode: SnapshotMode.permissive,
        painter: _painter,
        child: widget.child,
      );
}

class _GeniePainter extends SnapshotPainter {
  _GeniePainter({required this.animation, required this.origin}) {
    animation.addListener(notifyListeners);
  }

  static const int _rows = 48;
  static const int _columns = 8;

  final Animation<double> animation;
  final Rect origin;

  @override
  void dispose() {
    animation.removeListener(notifyListeners);
    super.dispose();
  }

  /// Maps a point of the page (0..1 on both axes) to where the cloth currently is.
  Offset _project(double u, double v, Size size) {
    final farthest = math.max(origin.center.dy, size.height - origin.center.dy);
    final distance = ((v * size.height - origin.center.dy).abs() / farthest).clamp(0.0, 1.0);
    // Rows next to the lamp are swallowed first and released last.
    final hidden = Curves.easeInOutCubic.transform(
      ((1 - animation.value) * 2 - distance).clamp(0.0, 1.0),
    );
    return Offset(
      ui.lerpDouble(u * size.width, origin.left + u * origin.width, hidden)!,
      ui.lerpDouble(v * size.height, origin.top + v * origin.height, hidden)!,
    );
  }

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    final positions = <Offset>[];
    final texture = <Offset>[];
    final indices = <int>[];
    for (var row = 0; row <= _rows; row++) {
      for (var column = 0; column <= _columns; column++) {
        final u = column / _columns;
        final v = row / _rows;
        positions.add(offset + _project(u, v, size));
        texture.add(Offset(u * image.width, v * image.height));
        if (row < _rows && column < _columns) {
          final i = row * (_columns + 1) + column;
          final below = i + _columns + 1;
          indices.addAll([i, i + 1, below, i + 1, below + 1, below]);
        }
      }
    }

    final vertices = ui.Vertices(
      VertexMode.triangles,
      positions,
      textureCoordinates: texture,
      indices: indices,
    );
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.medium,
    );
    // Fades only while the cloth is still inside the lamp.
    final opacity = (animation.value * 8).clamp(0.0, 1.0);
    context.canvas.drawVertices(
      vertices,
      BlendMode.modulate,
      Paint()
        ..shader = shader
        ..color = Colors.white.withValues(alpha: opacity),
    );
    vertices.dispose();
    shader.dispose();
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) =>
      painter(context, offset);

  @override
  bool shouldRepaint(_GeniePainter oldPainter) =>
      oldPainter.animation != animation || oldPainter.origin != origin;
}
