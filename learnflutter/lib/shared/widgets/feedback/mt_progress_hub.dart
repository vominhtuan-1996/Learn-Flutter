import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

enum _HudState { busy, success, error }

class _HudContent {
  const _HudContent(this.state, {this.message, this.progress});

  final _HudState state;
  final String? message;

  /// 0 to 1, or null when it is not known.
  final double? progress;
}

/// One card over the whole app that says what is going on.
///
/// Calling [show], [success] or [error] while it is open changes the card in place.
class MTProgressHub {
  MTProgressHub._();

  static OverlayEntry? _entry;
  static Timer? _timer;
  static final _content = ValueNotifier(const _HudContent(_HudState.busy));

  static bool get isShowing => _entry != null;

  /// Blocks the app until [hide], [success] or [error]. Call it again to update [progress].
  static void show(BuildContext context, {String? message, double? progress}) => _open(
        context,
        _HudContent(_HudState.busy, message: message, progress: progress?.clamp(0.0, 1.0)),
      );

  /// Shows a check mark and goes away by itself.
  static void success(BuildContext context, {String? message}) =>
      _open(context, _HudContent(_HudState.success, message: message), closes: true);

  /// Shows a cross and goes away by itself.
  static void error(BuildContext context, {String? message}) =>
      _open(context, _HudContent(_HudState.error, message: message), closes: true);

  static void hide() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  static void _open(BuildContext context, _HudContent content, {bool closes = false}) {
    _timer?.cancel();
    _timer = closes ? Timer(const Duration(milliseconds: 1600), hide) : null;
    _content.value = content;
    if (_entry != null) return;
    final entry = _entry = OverlayEntry(builder: (_) => _HudCard(content: _content));
    Overlay.of(context, rootOverlay: true).insert(entry);
  }
}

class _HudCard extends StatefulWidget {
  const _HudCard({required this.content});

  final ValueNotifier<_HudContent> content;

  @override
  State<_HudCard> createState() => _HudCardState();
}

class _HudCardState extends State<_HudCard> with TickerProviderStateMixin {
  late final AnimationController _spin;

  /// Draws the check mark or the cross.
  late final AnimationController _mark;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat();
    _mark = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    widget.content.addListener(_onContent);
    _onContent();
  }

  @override
  void dispose() {
    widget.content.removeListener(_onContent);
    _spin.dispose();
    _mark.dispose();
    super.dispose();
  }

  void _onContent() {
    widget.content.value.state == _HudState.busy ? _mark.value = 0 : _mark.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (_, open, child) => Opacity(
          opacity: open,
          child: Stack(
            children: [
              const ModalBarrier(dismissible: false, color: Colors.black38),
              Center(child: Transform.scale(scale: 0.85 + 0.15 * open, child: child)),
            ],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Material(
              color: const Color(0xB3111827),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 140, maxWidth: 260),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ValueListenableBuilder(
                      valueListenable: widget.content,
                      builder: (_, content, __) => Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox.square(
                            dimension: 60,
                            child: CustomPaint(
                              painter: _HudPainter(content: content, spin: _spin, mark: _mark),
                              child: content.progress == null
                                  ? null
                                  : Center(
                                      child: Text(
                                        '${(content.progress! * 100).round()}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          if (content.message case final message? when message.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                message,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white, fontSize: 15),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _HudPainter extends CustomPainter {
  _HudPainter({required this.content, required this.spin, required this.mark})
      : super(repaint: Listenable.merge([spin, mark]));

  final _HudContent content;
  final Animation<double> spin;
  final Animation<double> mark;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 5.0;
    final center = size.center(Offset.zero);
    final ring = Rect.fromCircle(center: center, radius: size.width / 2 - width / 2);
    Paint stroke(Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width
      ..color = color;

    if (content.state == _HudState.busy) {
      canvas.drawOval(ring, stroke(Colors.white24));
      final progress = content.progress;
      if (progress != null) {
        canvas.drawArc(
          ring,
          -math.pi / 2,
          progress * math.pi * 2,
          false,
          stroke(const Color(0xFF38BDF8)),
        );
      } else {
        // The arc stretches and shrinks while it turns.
        final stretch = 0.6 + 1.6 * (1 - math.cos(spin.value * math.pi * 2)) / 2;
        canvas.drawArc(ring, spin.value * math.pi * 2, stretch, false, stroke(Colors.white));
      }
      return;
    }

    final isSuccess = content.state == _HudState.success;
    final color = isSuccess ? const Color(0xFF4ADE80) : const Color(0xFFF87171);
    final turn = Curves.easeOut.transform((mark.value / 0.6).clamp(0.0, 1.0));
    final draw = Curves.easeOut.transform(((mark.value - 0.4) / 0.6).clamp(0.0, 1.0));
    final r = size.width * 0.2;
    final path = isSuccess
        ? (Path()
          ..moveTo(center.dx - r, center.dy)
          ..lineTo(center.dx - r * 0.25, center.dy + r * 0.75)
          ..lineTo(center.dx + r * 1.1, center.dy - r * 0.75))
        : (Path()
          ..moveTo(center.dx - r * 0.8, center.dy - r * 0.8)
          ..lineTo(center.dx + r * 0.8, center.dy + r * 0.8)
          ..moveTo(center.dx + r * 0.8, center.dy - r * 0.8)
          ..lineTo(center.dx - r * 0.8, center.dy + r * 0.8));
    canvas.drawArc(ring, -math.pi / 2, turn * math.pi * 2, false, stroke(color));
    if (draw == 0) return;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * draw), stroke(color));
    }
  }

  @override
  bool shouldRepaint(_HudPainter old) => old.content != content;
}
