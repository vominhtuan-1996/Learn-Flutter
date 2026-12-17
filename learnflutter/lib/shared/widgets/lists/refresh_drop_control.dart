import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Scroll view whose pull-to-refresh is a drop of water: it stretches while pulled, breaks off
/// when the refresh starts, then shows whether [onRefresh] succeeded or threw.
class DropWaterRefresh extends StatefulWidget {
  const DropWaterRefresh({
    super.key,
    required this.slivers,
    required this.onRefresh,
    this.controller,
    this.color,
    this.onColor,
  });

  final List<Widget> slivers;

  /// An error is caught and shown as a failed refresh.
  final Future<void> Function() onRefresh;
  final ScrollController? controller;

  /// Defaults to the theme's primary color.
  final Color? color;
  final Color? onColor;

  @override
  State<DropWaterRefresh> createState() => _DropWaterRefreshState();
}

class _DropWaterRefreshState extends State<DropWaterRefresh> with TickerProviderStateMixin {
  static const double _triggerDistance = 110;
  static const double _restingHeight = 76;

  /// Keeps the tick or cross on screen long enough to be read.
  static const _resultDuration = Duration(milliseconds: 650);

  late final _detach = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 1));
  late final _result = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    // Not lazily: a screen closed before any pull would first create them in dispose.
    _detach.value = 0;
    _spin.value = 0;
    _result.value = 0;
  }

  @override
  void dispose() {
    _detach.dispose();
    _spin.dispose();
    _result.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    _result.value = 0;
    _detach.forward(from: 0);
    _spin.repeat();
    var hasFailed = false;
    try {
      await widget.onRefresh();
    } catch (error) {
      debugPrint('Refresh failed: $error');
      hasFailed = true;
    }
    if (!mounted) return;
    _spin.stop();
    setState(() => _hasFailed = hasFailed);
    _result.forward(from: 0);
    await Future<void>.delayed(_resultDuration);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CustomScrollView(
      controller: widget.controller,
      // The drop lives in the overscroll, which only bouncing physics have.
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        CupertinoSliverRefreshControl(
          refreshTriggerPullDistance: _triggerDistance,
          refreshIndicatorExtent: _restingHeight,
          onRefresh: _refresh,
          builder: (_, mode, pulled, ___, ____) => Semantics(
            label: _labelFor(mode),
            liveRegion: true,
            child: ClipRect(
              child: CustomPaint(
                size: Size.infinite,
                painter: _DropPainter(
                  isDetached:
                      mode != RefreshIndicatorMode.drag && mode != RefreshIndicatorMode.inactive,
                  pull: (pulled / _triggerDistance).clamp(0.0, 1.0),
                  detach: _detach,
                  spin: _spin,
                  result: _result,
                  hasFailed: _hasFailed,
                  color: widget.color ?? colors.primary,
                  onColor: widget.onColor ?? colors.onPrimary,
                ),
              ),
            ),
          ),
        ),
        ...widget.slivers,
      ],
    );
  }

  String? _labelFor(RefreshIndicatorMode mode) => switch (mode) {
        RefreshIndicatorMode.armed || RefreshIndicatorMode.refresh => 'Đang làm mới',
        RefreshIndicatorMode.done => _hasFailed ? 'Làm mới thất bại' : 'Đã làm mới',
        _ => null,
      };
}

class _DropPainter extends CustomPainter {
  _DropPainter({
    required this.isDetached,
    required this.pull,
    required this.detach,
    required this.spin,
    required this.result,
    required this.hasFailed,
    required this.color,
    required this.onColor,
  }) : super(repaint: Listenable.merge([detach, spin, result]));

  static const double _radius = 19;

  final bool isDetached;

  /// 0 = not pulled, 1 = far enough to refresh.
  final double pull;
  final Animation<double> detach;
  final Animation<double> spin;
  final Animation<double> result;
  final bool hasFailed;
  final Color color;
  final Color onColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height < 1) return;
    isDetached ? _paintFreeDrop(canvas, size) : _paintHangingDrop(canvas, size);
  }

  /// The drop and the surface it hangs from, joined by a neck that gets thinner.
  void _paintHangingDrop(Canvas canvas, Size size) {
    final x = size.width / 2;
    final radius = lerpDouble(4, _radius, Curves.easeOut.transform(pull))!;
    final y = math.max(0.0, size.height - radius - 14);
    final shoulder = lerpDouble(52, 34, pull)!;
    final neck = lerpDouble(radius, 3, Curves.easeIn.transform(pull))!;
    final path = Path()
      ..moveTo(x - shoulder, 0)
      ..quadraticBezierTo(x - neck, 0, x - neck, y * 0.45)
      // Arrives vertically, so the side of the drop has no corner.
      ..cubicTo(x - neck, y * 0.75, x - radius, y - radius * 0.9, x - radius, y)
      ..arcToPoint(Offset(x + radius, y), radius: Radius.circular(radius), clockwise: false)
      ..cubicTo(x + radius, y - radius * 0.9, x + neck, y * 0.75, x + neck, y * 0.45)
      ..quadraticBezierTo(x + neck, 0, x + shoulder, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _paintFreeDrop(Canvas canvas, Size size) {
    final t = detach.value;
    final x = size.width / 2;
    final center = Offset(x, size.height / 2);

    // What is left of the neck snaps back and quivers on the surface.
    final sag = 34 * math.exp(-5 * t) * math.cos(t * 16);
    if (sag > 0.5) {
      canvas.drawPath(
        Path()
          ..moveTo(x - 34, 0)
          ..quadraticBezierTo(x - 6, 0, x, sag)
          ..quadraticBezierTo(x + 6, 0, x + 34, 0)
          ..close(),
        Paint()..color = color,
      );
    }
    if (t < 1) {
      canvas.drawCircle(
        center,
        _radius + 24 * Curves.easeOut.transform(t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.5 * (1 - t)),
      );
    }

    // Wobbles between tall and wide, and shrinks away while the list closes over it.
    final wobble = 0.24 * math.exp(-4 * t) * math.cos(t * 18);
    final scale = (size.height / 60).clamp(0.0, 1.0);
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: center,
          width: _radius * 2 * (1 - wobble) * scale,
          height: _radius * 2 * (1 + wobble) * scale,
        ),
        Paint()..color = color,
      )
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale);
    _paintStatus(canvas);
    canvas.restore();
  }

  void _paintStatus(Canvas canvas) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.6
      ..color = onColor;
    if (result.value == 0) {
      final start = spin.value * 2 * math.pi;
      final sweep = math.pi * (0.9 + 0.5 * math.sin(start));
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 9),
        start * 2,
        sweep,
        false,
        pen,
      );
      return;
    }
    final mark = hasFailed
        ? (Path()
          ..moveTo(-5.5, -5.5)
          ..lineTo(5.5, 5.5)
          ..moveTo(5.5, -5.5)
          ..lineTo(-5.5, 5.5))
        : (Path()
          ..moveTo(-7, 0.5)
          ..lineTo(-2, 5.5)
          ..lineTo(7.5, -5));
    // Draws the mark as if by hand.
    final metrics = mark.computeMetrics().toList();
    var left = metrics.fold(0.0, (sum, metric) => sum + metric.length) * result.value;
    for (final metric in metrics) {
      if (left <= 0) break;
      canvas.drawPath(metric.extractPath(0, math.min(left, metric.length)), pen);
      left -= metric.length;
    }
  }

  @override
  bool shouldRepaint(_DropPainter oldDelegate) => true;
}
