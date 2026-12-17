import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:learnflutter/features/graphics/drawing_controller.dart';

/// Draws with every finger that touches it.
class DrawingCanvas extends StatefulWidget {
  const DrawingCanvas({super.key, required this.controller});

  final DrawingController controller;

  @override
  State<DrawingCanvas> createState() => _DrawingCanvasState();
}

class _DrawingCanvasState extends State<DrawingCanvas> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  DrawingController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _controller.addListener(_updateTicker);
  }

  @override
  void dispose() {
    _controller.removeListener(_updateTicker);
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final passed = elapsed - _last;
    _last = elapsed;
    _controller.tick(passed.inMicroseconds / Duration.microsecondsPerSecond);
  }

  /// Costs nothing while the drawing stands still.
  void _updateTicker() {
    // Playing back is asked for, the rest is decoration.
    final isMoving =
        _controller.isReplaying || _controller.isMoving && !MediaQuery.disableAnimationsOf(context);
    if (isMoving == _ticker.isActive) return;
    if (isMoving) {
      _last = Duration.zero;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
        // Claims every touch at once, so that a stroke from the edge does not close the page.
        gestures: {
          EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
            EagerGestureRecognizer.new,
            (_) {},
          ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => _controller.start(
            event.pointer,
            event.localPosition,
            event.timeStamp,
            context.size!,
          ),
          onPointerMove: (event) =>
              _controller.move(event.pointer, event.localPosition, event.timeStamp),
          onPointerUp: (event) => _controller.end(event.pointer),
          onPointerCancel: (event) => _controller.end(event.pointer),
          child: ClipRect(
            child: CustomPaint(size: Size.infinite, painter: _DrawingPainter(_controller)),
          ),
        ),
      );
}

class _DrawingPainter extends CustomPainter {
  const _DrawingPainter(this.controller) : super(repaint: controller);

  final DrawingController controller;

  @override
  void paint(Canvas canvas, Size size) => controller.paint(canvas, size);

  @override
  bool shouldRepaint(_DrawingPainter old) => old.controller != controller;
}
