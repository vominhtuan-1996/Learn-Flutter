import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/core/utils/vn_format.dart';
import 'package:learnflutter/shared/widgets/navigation/sliver_appbar/balance_bar.dart';

export 'package:learnflutter/shared/widgets/navigation/sliver_appbar/balance_bar.dart'
    show BalanceInfo, BalanceSide;

/// [BalanceBar] on a colored card with a liquid edge between the two sides.
///
/// - Tap a side, or drag the edge, to give that side more room.
/// - When an amount changes for the same [BalanceInfo.id], coins fly in, out or across.
class BalanceBarView extends StatefulWidget {
  const BalanceBarView({
    super.key,
    required this.info,
    this.selected,
    this.onSideTap,
    this.startsHidden = false,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.balanceColors = const [Color(0xFFE11D48), Color(0xFF9F1239)],
    this.fundsColors = const [Color(0xFF2563EB), Color(0xFF1E3A8A)],
  });

  final BalanceInfo info;

  /// The side given more room. Null splits the card evenly.
  final BalanceSide? selected;

  /// A side was tapped, or the edge was dragged in its favour.
  final ValueChanged<BalanceSide>? onSideTap;
  final bool startsHidden;
  final BorderRadius borderRadius;
  final List<Color> balanceColors;
  final List<Color> fundsColors;

  @override
  State<BalanceBarView> createState() => _BalanceBarViewState();
}

class _BalanceBarViewState extends State<BalanceBarView> with TickerProviderStateMixin {
  static const double _verticalPadding = 10;
  static const double _minSplit = 0.34;
  static const double _maxSplit = 0.72;

  /// Loose on purpose: the edge swings a few times before it rests.
  static const _liquid = SpringDescription(mass: 1, stiffness: 190, damping: 13);

  late final _edge = AnimationController.unbounded(vsync: this, value: _splitFor(widget.selected));
  late final _event = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 1300),
  );
  late double _target = _splitFor(widget.selected);
  late bool _isHidden = widget.startsHidden;

  int _balanceDelta = 0;
  int _fundsDelta = 0;

  static double _splitFor(BalanceSide? side) => switch (side) {
        BalanceSide.balance => 0.6,
        BalanceSide.funds => 0.48,
        null => 0.54,
      };

  @override
  void didUpdateWidget(BalanceBarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_splitFor(widget.selected) != _target) _settle(_splitFor(widget.selected));

    final before = oldWidget.info;
    final after = widget.info;
    if (before.id != after.id) {
      _event.value = 1; // Another account: the difference is not a transaction.
    } else if (before.balance != after.balance || before.funds != after.funds) {
      _balanceDelta = after.balance - before.balance;
      _fundsDelta = after.funds - before.funds;
      HapticFeedback.lightImpact();
      if (!MediaQuery.disableAnimationsOf(context)) _event.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _edge.dispose();
    _event.dispose();
    super.dispose();
  }

  void _settle(double target, [double velocity = 0]) {
    _target = target;
    if (MediaQuery.disableAnimationsOf(context)) {
      _edge.value = target;
    } else {
      _edge.animateWith(SpringSimulation(_liquid, _edge.value, target, velocity));
    }
  }

  void _onDragEnd(DragEndDetails details, double width) {
    final velocity = details.velocity.pixelsPerSecond.dx / width;
    // Where the edge was heading, not just where it was let go.
    final side =
        _edge.value + velocity * 0.15 > _splitFor(null) ? BalanceSide.balance : BalanceSide.funds;
    final canSelect = widget.onSideTap != null;
    _settle(_splitFor(canSelect ? side : widget.selected), velocity);
    if (canSelect && side != widget.selected) widget.onSideTap!(side);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          onHorizontalDragUpdate: (details) =>
              _edge.value = (_edge.value + details.delta.dx / width).clamp(_minSplit, _maxSplit),
          onHorizontalDragEnd: (details) => _onDragEnd(details, width),
          onHorizontalDragCancel: () => _settle(_target),
          child: AnimatedBuilder(
            animation: Listenable.merge([_edge, _event]),
            builder: (_, __) => Transform.translate(
              offset: Offset(_shake, 0),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _buildCard(),
                  if (_event.value < 1) ...[
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _CoinPainter(
                            progress: _event.value,
                            split: _split,
                            balanceDelta: _balanceDelta,
                            fundsDelta: _fundsDelta,
                          ),
                        ),
                      ),
                    ),
                    // Would give the hidden amounts away.
                    if (!_isHidden) ...[
                      _buildDelta(_balanceDelta, left: 22),
                      _buildDelta(_fundsDelta, left: width * _split + 22),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  double get _split => _edge.value.clamp(0.2, 0.85);

  /// A short refusal-like shake when money only leaves.
  double get _shake {
    final isSpending = _balanceDelta < 0 && _fundsDelta <= 0;
    if (!isSpending || _event.value >= 0.35) return 0;
    final t = _event.value / 0.35;
    return math.sin(t * math.pi * 5) * 6 * (1 - t);
  }

  Widget _buildCard() => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: widget.borderRadius,
          child: CustomPaint(
            painter: _BalancePainter(
              split: _split,
              swing: (_edge.velocity * -0.06).clamp(-0.06, 0.06),
              sheen: _balanceDelta > 0 || _fundsDelta > 0 ? _event.value : 1,
              balanceColors: widget.balanceColors,
              fundsColors: widget.fundsColors,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
              child: BalanceBar(
                info: widget.info,
                split: _split,
                isHidden: _isHidden,
                onToggleHidden: () => setState(() => _isHidden = !_isHidden),
                onSideTap: widget.onSideTap,
                foregroundColor: Colors.white,
                // Clear of the curve on both sides.
                contentPadding: const EdgeInsets.only(left: 22, right: 14),
              ),
            ),
          ),
        ),
      );

  Widget _buildDelta(int delta, {required double left}) {
    if (delta == 0) return const SizedBox.shrink();
    final t = _event.value;
    final isGain = delta > 0;
    return Positioned(
      left: left,
      top: 4 - 34 * Curves.easeOutCubic.transform(t),
      child: IgnorePointer(
        child: Opacity(
          opacity: _rampInOut(t),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isGain ? const Color(0xFF16A34A) : const Color(0xFF334155),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              child: Text(
                '${isGain ? '+' : ''}${formatAmount(delta)} ₫',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Quick in, long hold, soft out.
  static double _rampInOut(double t) =>
      t < 0.15 ? t / 0.15 : (1 - ((t - 0.7) / 0.3).clamp(0.0, 1.0));
}

class _BalancePainter extends CustomPainter {
  const _BalancePainter({
    required this.split,
    required this.swing,
    required this.sheen,
    required this.balanceColors,
    required this.fundsColors,
  });

  /// Half the width of the S-shaped edge at rest.
  static const double _curve = 20;

  final double split;

  /// How far the middle of the edge lags behind its ends, as a share of the width.
  final double swing;

  /// Position of the light sweeping over the card. 0 and 1 are both off the card.
  final double sheen;
  final List<Color> balanceColors;
  final List<Color> fundsColors;

  @override
  void paint(Canvas canvas, Size size) {
    final card = Offset.zero & size;
    final edge = size.width * split;
    final middle = edge + size.width * swing;
    Paint fill(List<Color> colors) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(card);

    final balance = Path()
      ..lineTo(edge - _curve, 0)
      ..cubicTo(middle, 0, middle, size.height, edge + _curve, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas
      ..drawRect(card, fill(fundsColors))
      ..drawPath(
        balance.shift(const Offset(4, 0)),
        Paint()
          ..color = Colors.black45
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..drawPath(balance, fill(balanceColors));

    if (sheen <= 0 || sheen >= 1) return;
    const beam = 90.0;
    final x = -beam * 2 + (size.width + beam * 3) * Curves.easeInOut.transform(sheen);
    final light = Rect.fromLTWH(x, 0, beam, size.height);
    canvas
      ..save()
      ..skew(-0.35, 0)
      ..drawRect(
        light,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00FFFFFF), Color(0x66FFFFFF), Color(0x00FFFFFF)],
          ).createShader(light),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_BalancePainter oldDelegate) =>
      oldDelegate.split != split ||
      oldDelegate.swing != swing ||
      oldDelegate.sheen != sheen ||
      oldDelegate.balanceColors != balanceColors ||
      oldDelegate.fundsColors != fundsColors;
}

/// Coins that show where the money went: into a side, out of it, or from one to the other.
class _CoinPainter extends CustomPainter {
  const _CoinPainter({
    required this.progress,
    required this.split,
    required this.balanceDelta,
    required this.fundsDelta,
  });

  static const int _coins = 12;
  static const double _radius = 7;

  /// Share of the animation between the first and the last coin.
  static const double _stagger = 0.4;

  final double progress;
  final double split;
  final int balanceDelta;
  final int fundsDelta;

  @override
  void paint(Canvas canvas, Size size) {
    final balance = Offset(size.width * split * 0.45, size.height * 0.55);
    final funds = Offset(size.width * (split + (1 - split) * 0.45), size.height * 0.55);
    final isTransfer = balanceDelta.sign * fundsDelta.sign < 0;
    if (isTransfer) {
      _stream(
        canvas,
        from: balanceDelta < 0 ? balance : funds,
        to: balanceDelta < 0 ? funds : balance,
        lift: 46,
      );
      return;
    }
    for (final (delta, side) in [(balanceDelta, balance), (fundsDelta, funds)]) {
      final outside = side + const Offset(0, -110);
      if (delta > 0) _stream(canvas, from: outside, to: side, spread: 70);
      if (delta < 0) _stream(canvas, from: side, to: side + const Offset(0, 120), spread: 60);
    }
  }

  void _stream(
    Canvas canvas, {
    required Offset from,
    required Offset to,
    double spread = 16,
    double lift = 0,
  }) {
    final random = math.Random(9);
    for (var i = 0; i < _coins; i++) {
      final start = _stagger * i / _coins;
      final wobble = (random.nextDouble() - 0.5) * 2 * spread;
      final spin = 2 + random.nextDouble() * 3;
      final t = ((progress - start) / (1 - _stagger)).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;

      final eased = Curves.easeInOut.transform(t);
      final arch = math.sin(math.pi * t);
      final position = Offset.lerp(from, to, eased)! + Offset(wobble * arch, -lift * arch);
      final fade = math.min(1.0, arch * 3);
      // A coin seen while it turns is an ellipse that narrows to its edge.
      final width = _radius * 2 * (0.25 + 0.75 * math.cos(t * spin * math.pi).abs());
      final coin = Rect.fromCenter(center: position, width: width, height: _radius * 2);
      canvas
        ..drawOval(coin, Paint()..color = const Color(0xFFFBBF24).withValues(alpha: fade))
        ..drawOval(
          coin.deflate(1.2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = const Color(0xFFB45309).withValues(alpha: fade),
        );
    }
  }

  @override
  bool shouldRepaint(_CoinPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.split != split;
}
