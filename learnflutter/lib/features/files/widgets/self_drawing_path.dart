import 'package:flutter/material.dart';

/// Draws [paths] as if by hand, all at the same time.
class SelfDrawingPath extends StatefulWidget {
  const SelfDrawingPath({
    super.key,
    required this.size,
    required this.paths,
    required this.color,
    this.strokeWidth = 3,
    this.finished,
  });

  /// The area that [paths] is drawn for. It is scaled to fit.
  final Size size;
  final List<Path> paths;
  final Color color;
  final double strokeWidth;

  /// Takes the place of the lines once they are drawn. Without it they stay.
  final Widget? finished;

  @override
  State<SelfDrawingPath> createState() => _SelfDrawingPathState();
}

class _SelfDrawingPathState extends State<SelfDrawingPath> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.value > 0) return;
    MediaQuery.disableAnimationsOf(context) ? _controller.value = 1 : _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _controller, curve: const Interval(0.75, 1));
    final lines = CustomPaint(
      size: widget.size,
      painter: _PathPainter(
        paths: widget.paths,
        color: widget.color,
        strokeWidth: widget.strokeWidth,
        progress: CurvedAnimation(
          parent: _controller,
          curve: const Interval(0, 0.8, curve: Curves.easeInOut),
        ),
      ),
    );
    final finished = widget.finished;
    return GestureDetector(
      onTap: () => _controller.forward(from: 0),
      child: FittedBox(
        child: finished == null
            ? lines
            : Stack(
                children: [
                  FadeTransition(opacity: ReverseAnimation(fade), child: lines),
                  Positioned.fill(child: FadeTransition(opacity: fade, child: finished)),
                ],
              ),
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter({
    required this.paths,
    required this.color,
    required this.strokeWidth,
    required this.progress,
  }) : super(repaint: progress);

  final List<Path> paths;
  final Color color;
  final double strokeWidth;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth
      ..color = color;
    for (final path in paths) {
      for (final metric in path.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * progress.value), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.paths != paths || old.color != color || old.strokeWidth != strokeWidth;
}
