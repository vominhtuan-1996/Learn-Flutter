import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/features/scroll_physic/scroll_effect.dart';
import 'package:learnflutter/features/scroll_physic/widgets/item_effects.dart';
import 'package:learnflutter/features/scroll_physic/widgets/scroll_motion.dart';

/// A list of cards with the chosen physics and effect, and a readout of its speed.
class ScrollEffectPage extends StatefulWidget {
  const ScrollEffectPage({super.key, required this.effect});

  final ScrollEffect effect;

  @override
  State<ScrollEffectPage> createState() => _ScrollEffectPageState();
}

class _ScrollEffectPageState extends State<ScrollEffectPage> with SingleTickerProviderStateMixin {
  static const double _itemExtent = 132;

  /// A hard fling, which counts as full speed for the effects.
  static const double _fullSpeed = 4500;

  late final ScrollController _controller;
  late final ScrollMotion _motion;
  int _lastItem = 0;

  ScrollEffect get _effect => widget.effect;

  /// Few enough to fit the screen, to show that it bounces anyway.
  int get _itemCount => _effect == ScrollEffect.alwaysBounce ? 3 : 60;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _motion = ScrollMotion(controller: _controller, vsync: this);
    if (_effect.ticks) _controller.addListener(_tick);
  }

  @override
  void dispose() {
    _motion.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _tick() {
    final item = (_controller.offset / _itemExtent).round();
    if (item == _lastItem) return;
    _lastItem = item;
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_effect.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(child: Text(_effect.hint)),
                  const SizedBox(width: 12),
                  _SpeedReadout(motion: _motion),
                ],
              ),
            ),
            Expanded(
              child: ClipRect(
                child: LayoutBuilder(
                  builder: (_, constraints) => Stack(
                    children: [
                      if (_effect == ScrollEffect.blackHole)
                        const Align(alignment: Alignment.topCenter, child: _Hole()),
                      _buildList(constraints.maxWidth, constraints.maxHeight),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(double width, double viewport) {
    final effect = MediaQuery.disableAnimationsOf(context) ? null : _effect.effect;
    return Listener(
      onPointerDown: (event) => _motion.touch = event.localPosition.dy,
      onPointerMove: (event) => _motion.touch = event.localPosition.dy,
      child: ListView.builder(
        controller: _controller,
        physics: _effect.physicsFor(_itemExtent),
        itemExtent: _itemExtent,
        // Lets the last card reach the top, where the snapping ones stop.
        padding: EdgeInsets.only(
          bottom: _effect.ticks ? math.max(0, viewport - _itemExtent) : 0,
        ),
        itemCount: _itemCount,
        itemBuilder: (_, index) {
          final card = RepaintBoundary(child: _Card(index: index));
          if (effect == null) return card;
          return AnimatedBuilder(
            animation: _motion,
            builder: (_, child) => effect(
              ItemFrame(
                index: index,
                top: index * _itemExtent - _motion.pixels,
                extent: _itemExtent,
                width: width,
                viewport: viewport,
                pixels: _motion.pixels,
                velocity: (_motion.velocity / _fullSpeed).clamp(-1.0, 1.0),
                overscroll: _motion.overscroll,
                touch: ((_motion.touch ?? viewport / 2) / viewport).clamp(0.0, 1.0),
              ),
              child!,
            ),
            child: card,
          );
        },
      ),
    );
  }
}

class _SpeedReadout extends StatelessWidget {
  const _SpeedReadout({required this.motion});

  final ScrollMotion motion;

  @override
  // Fixed width: if the row re-wrapped, the list would change height in the middle of a fling
  // and start it over.
  Widget build(BuildContext context) => SizedBox(
        width: 92,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: AnimatedBuilder(
            animation: motion,
            builder: (context, _) => Text(
              '${motion.velocity.round()} px/s',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final color = HSLColor.fromAHSL(1, index * 23 % 360, 0.62, 0.52);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.toColor(), color.withLightness(0.36).toColor()],
          ),
        ),
        child: Center(
          child: Text(
            '${index + 1}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _Hole extends StatelessWidget {
  const _Hole();

  @override
  Widget build(BuildContext context) => Container(
        width: 90,
        height: 34,
        margin: const EdgeInsets.only(top: 8),
        decoration: const BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.all(Radius.elliptical(45, 17)),
          boxShadow: [BoxShadow(color: Color(0xFFF97316), blurRadius: 22, spreadRadius: 4)],
        ),
      );
}
