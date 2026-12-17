import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/matix/widgets/demo_frame.dart';
import 'package:learnflutter/features/matix/widgets/space.dart';

class CylinderDemo extends StatefulWidget {
  const CylinderDemo({super.key});

  @override
  State<CylinderDemo> createState() => _CylinderDemoState();
}

class _CylinderDemoState extends State<CylinderDemo> with SingleTickerProviderStateMixin {
  static const _cards = <(IconData, String)>[
    (Icons.rocket_launch_rounded, 'Phóng'),
    (Icons.landscape_rounded, 'Núi'),
    (Icons.sailing_rounded, 'Biển'),
    (Icons.music_note_rounded, 'Nhạc'),
    (Icons.camera_rounded, 'Ảnh'),
    (Icons.local_cafe_rounded, 'Cà phê'),
    (Icons.pets_rounded, 'Thú cưng'),
    (Icons.park_rounded, 'Rừng'),
    (Icons.castle_rounded, 'Lâu đài'),
  ];
  static const _cardSize = Size(130, 180);
  static const double _gap = 14;
  static const double _step = 2 * math.pi / 9;

  /// How far a flick coasts, in seconds at its release speed.
  static const double _coast = 0.25;

  /// Distance from the axis at which neighbouring cards just do not touch.
  static final double _radius = (_cardSize.width + _gap) / 2 / math.tan(_step / 2);

  /// Ring angle, unbounded so it can keep turning the same way.
  late final _angle = AnimationController.unbounded(vsync: this);

  @override
  void dispose() {
    _angle.dispose();
    super.dispose();
  }

  void _settle(double target) => _angle.animateTo(
        (target / _step).round() * _step,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      );

  /// Angle of a card from the front, between -pi and pi.
  double _fromFront(int index) {
    final angle = (index * _step + _angle.value) % (2 * math.pi);
    return angle > math.pi ? angle - 2 * math.pi : angle;
  }

  @override
  Widget build(BuildContext context) {
    assert(_cards.length == 9, '_step assumes nine cards');
    return DemoFrame(
      description: 'Vuốt ngang để quay, chạm một thẻ để đưa nó ra trước. Ba ma trận cho mỗi thẻ: '
          'đẩy ra vành, xoay quanh trục, rồi lùi cả vòng về sau.',
      stage: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragDown: (_) => _angle.stop(),
        onHorizontalDragCancel: () => _settle(_angle.value),
        onHorizontalDragUpdate: (details) => _angle.value += details.delta.dx / _radius,
        onHorizontalDragEnd: (details) => _settle(
          _angle.value + details.velocity.pixelsPerSecond.dx * _coast / _radius,
        ),
        child: AnimatedBuilder(
          animation: _angle,
          builder: (_, __) {
            // Cards near the back first, so the front ones cover them.
            final order = [for (var i = 0; i < _cards.length; i++) i]
              ..sort((a, b) => _fromFront(b).abs().compareTo(_fromFront(a).abs()));
            return Stack(
              alignment: Alignment.center,
              children: [for (final index in order) _buildCard(index)],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCard(int index) {
    final angle = _fromFront(index);
    final (icon, label) = _cards[index];
    final hue = 360 * index / _cards.length;
    final light = 0.35 + 0.65 * (math.cos(angle) + 1) / 2;
    Color shade(double lightness) => HSLColor.fromAHSL(1, hue, 0.65, lightness * light).toColor();

    return Transform(
      key: ValueKey(index),
      alignment: Alignment.center,
      transform: perspectiveMatrix()
        ..multiply(Matrix4.rotationX(0.14))
        ..multiply(Matrix4.translationValues(0, 0, _radius))
        ..multiply(Matrix4.rotationY(-angle))
        ..multiply(Matrix4.translationValues(0, 0, -_radius)),
      child: GestureDetector(
        onTap: () => _settle(_angle.value - angle),
        child: Container(
          width: _cardSize.width,
          height: _cardSize.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [shade(0.62), shade(0.38)],
            ),
          ),
          // Past a quarter turn we look at the back of the card.
          child: angle.abs() > math.pi / 2
              ? null
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 52, color: Colors.white),
                    const SizedBox(height: 10),
                    Text(
                      label,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
