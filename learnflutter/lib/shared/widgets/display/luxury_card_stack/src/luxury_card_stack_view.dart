import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/display/luxury_card_stack/src/luxury_card_controller.dart';

/// A looping deck: throw the top card and it flies out, then slides in behind the others.
class LuxuryCardStackView<T> extends StatefulWidget {
  const LuxuryCardStackView({
    super.key,
    required this.items,
    required this.cardBuilder,
    this.controller,
    this.visibleCount = 3,
    this.cardSize,
    this.onSwipeEnd,
    this.onCardTap,
  }) : assert(visibleCount > 0);

  final List<T> items;

  /// Disposed by the caller. Leave it out to let the widget manage its own.
  final LuxuryCardStackController? controller;
  final int visibleCount;

  /// Defaults to 80% of the available width, with a 1.6 aspect ratio.
  final Size? cardSize;

  /// `index` is the position in [items] and stays with the card wherever it is in the deck.
  final Widget Function(BuildContext context, T item, int index) cardBuilder;

  /// Called with the index in [items] of the card that went to the back.
  final ValueChanged<int>? onSwipeEnd;

  /// Called with the index in [items] of the top card.
  final ValueChanged<int>? onCardTap;

  @override
  State<LuxuryCardStackView<T>> createState() => _LuxuryCardStackViewState<T>();
}

class _LuxuryCardStackViewState<T> extends State<LuxuryCardStackView<T>>
    with SingleTickerProviderStateMixin {
  /// Right edge and scale step from one card to the next one down.
  static const double _peek = 22;
  static const double _scaleStep = 0.07;
  static const double _maxTilt = 0.16;

  LuxuryCardStackController? _ownController;

  LuxuryCardStackController get _controller =>
      widget.controller ?? (_ownController ??= LuxuryCardStackController(vsync: this));

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  Future<void> _onPanEnd(DragEndDetails details) async {
    final index = _indexAt(0);
    final thrown = await _controller.release(
      details.velocity.pixelsPerSecond,
      canTurn: widget.items.length > 1,
    );
    if (thrown && mounted) widget.onSwipeEnd?.call(index);
  }

  /// Index in the list of the card [depth] places below the top.
  int _indexAt(int depth) => (_controller.turns + depth) % widget.items.length;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            constraints.maxWidth.isFinite ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
        final card = widget.cardSize ?? Size(width * 0.8, width * 0.5);
        return SizedBox(
          height: card.height,
          width: width,
          child: GestureDetector(
            onTap: () {
              if (!_controller.isTurning) widget.onCardTap?.call(_indexAt(0));
            },
            onPanUpdate: (details) => _controller.updateDrag(details.delta),
            onPanEnd: _onPanEnd,
            onPanCancel: () => _controller.release(Offset.zero, canTurn: false),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: _buildDeck(context, card),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildDeck(BuildContext context, Size card) {
    final count = widget.items.length;
    final top = _buildTop(context, card);
    final below = [
      // One more than visible: it fades in while the others move up.
      for (var depth = math.min(widget.visibleCount, count - 1); depth >= 1; depth--)
        _place(context, card, _indexAt(depth), _Pose.resting(depth - _controller.advance)),
    ];
    // Halfway through, clear of the deck, the departing card changes from front to back.
    return _controller.departure < 0.5 ? [...below, top] : [top, ...below];
  }

  Widget _buildTop(BuildContext context, Size card) {
    final drag = _controller.drag;
    final tilt = (drag.dx / card.width).clamp(-1.0, 1.0) * _maxTilt;
    final held = _Pose(offset: drag, scale: 1, tilt: tilt, depth: 0);
    final t = _controller.departure;
    if (t == 0) return _place(context, card, _indexAt(0), held);

    // Far enough along its direction to be clear of the deck.
    final direction = _controller.direction;
    final reach = math.min(
      direction.dx == 0 ? double.infinity : card.width / direction.dx.abs(),
      direction.dy == 0 ? double.infinity : card.height / direction.dy.abs(),
    );
    final out = _Pose(
      offset: direction * reach * 1.02,
      scale: 0.94,
      tilt: direction.dx * _maxTilt,
      depth: 0,
    );
    final last = math.min(widget.items.length - 1, widget.visibleCount).toDouble();
    final pose = t < 0.5
        ? _Pose.lerp(held, out, Curves.easeOut.transform(t * 2))
        : _Pose.lerp(out, _Pose.resting(last), Curves.easeInOut.transform(t * 2 - 1));
    return _place(context, card, _indexAt(0), pose);
  }

  Widget _place(BuildContext context, Size card, int index, _Pose pose) {
    // Keeps the deck centered as a whole.
    final shift = (widget.visibleCount - 1) * _peek / 2;
    return Transform.translate(
      key: ValueKey(index),
      offset: pose.offset - Offset(shift, 0),
      child: Transform.rotate(
        angle: pose.tilt,
        child: Transform.scale(
          alignment: Alignment.centerRight,
          scale: pose.scale,
          child: Opacity(
            opacity: (widget.visibleCount - pose.depth).clamp(0.0, 1.0),
            child: SizedBox.fromSize(
              size: card,
              child: widget.cardBuilder(context, widget.items[index], index),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pose {
  const _Pose({
    required this.offset,
    required this.scale,
    required this.tilt,
    required this.depth,
  });

  _Pose.resting(this.depth)
      : offset = Offset(depth * _LuxuryCardStackViewState._peek, 0),
        scale = 1 - depth * _LuxuryCardStackViewState._scaleStep,
        tilt = 0;

  final Offset offset;
  final double scale;
  final double tilt;
  final double depth;

  static _Pose lerp(_Pose a, _Pose b, double t) => _Pose(
        offset: Offset.lerp(a.offset, b.offset, t)!,
        scale: a.scale + (b.scale - a.scale) * t,
        tilt: a.tilt + (b.tilt - a.tilt) * t,
        depth: a.depth + (b.depth - a.depth) * t,
      );
}
