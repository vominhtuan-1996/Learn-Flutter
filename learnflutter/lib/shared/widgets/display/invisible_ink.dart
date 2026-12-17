import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Hides [child] under a cloud of glittering specks that scatter when it is revealed.
/// Screen readers get [hiddenLabel] instead of the content while it is hidden.
class InvisibleInk extends StatefulWidget {
  const InvisibleInk({
    super.key,
    required this.isHidden,
    required this.child,
    this.color = Colors.white,
    this.hiddenLabel = 'Đã ẩn',
  });

  final bool isHidden;
  final Widget child;
  final Color color;
  final String hiddenLabel;

  @override
  State<InvisibleInk> createState() => _InvisibleInkState();
}

class _InvisibleInkState extends State<InvisibleInk> with TickerProviderStateMixin {
  /// 0 = readable, 1 = covered.
  late final _cover = AnimationController(
    vsync: this,
    value: widget.isHidden ? 1 : 0,
    duration: const Duration(milliseconds: 450),
  )..addStatusListener((_) => _updateGlitter());

  late final _glitter = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateGlitter();
  }

  @override
  void didUpdateWidget(InvisibleInk oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHidden == oldWidget.isHidden) return;
    widget.isHidden ? _cover.forward() : _cover.reverse();
  }

  /// Runs only while there are specks to see.
  void _updateGlitter() {
    if (_cover.isDismissed || MediaQuery.disableAnimationsOf(context)) {
      _glitter.stop();
    } else if (!_glitter.isAnimating) {
      _glitter.repeat();
    }
  }

  @override
  void dispose() {
    _cover.dispose();
    _glitter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: widget.isHidden ? widget.hiddenLabel : null,
        excludeSemantics: widget.isHidden,
        child: AnimatedBuilder(
          animation: _cover,
          builder: (_, child) => CustomPaint(
            foregroundPainter: _cover.isDismissed
                ? null
                : _InkPainter(cover: _cover, glitter: _glitter, color: widget.color),
            // Gone before the specks have fully formed, so digits never show through them.
            child: Opacity(opacity: (1 - _cover.value * 2).clamp(0.0, 1.0), child: child),
          ),
          child: widget.child,
        ),
      );
}

class _InkPainter extends CustomPainter {
  _InkPainter({required this.cover, required this.glitter, required this.color})
      : super(repaint: Listenable.merge([cover, glitter]));

  static const double _areaPerSpeck = 14;
  static const double _scatterDistance = 26;

  final Animation<double> cover;
  final Animation<double> glitter;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(3);
    final count = (size.width * size.height / _areaPerSpeck).clamp(40, 400).round();
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final home = Offset(random.nextDouble() * size.width, random.nextDouble() * size.height);
      final phase = random.nextDouble() * 2 * math.pi;
      final pace = 1 + random.nextInt(3);
      final angle = random.nextDouble() * 2 * math.pi;
      final radius = 0.5 + random.nextDouble() * 0.8;

      // Whole turns per cycle, so the loop has no visible seam.
      final time = glitter.value * 2 * math.pi * pace + phase;
      final drift = Offset(math.cos(time), math.sin(time)) * 1.8;
      final scatter = Offset.fromDirection(angle, _scatterDistance * (1 - cover.value));
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(time * 2));
      canvas.drawCircle(
        home + drift + scatter,
        radius,
        paint..color = color.withValues(alpha: twinkle * cover.value),
      );
    }
  }

  @override
  bool shouldRepaint(_InkPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.cover != cover;
}
