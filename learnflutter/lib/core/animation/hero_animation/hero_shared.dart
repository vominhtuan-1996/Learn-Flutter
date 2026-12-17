import 'package:flutter/material.dart';

const double heroCardRadius = 24;
const double heroDetailRadius = 40;

/// Straight path with even resizing. The default arc squeezes wide boxes such as text mid-flight.
RectTween heroStraightTween(Rect? begin, Rect? end) => RectTween(begin: begin, end: end);

/// Fade-only route: a sliding page would move the Hero's destination during the flight.
Route<void> heroRoute(
  BuildContext context, {
  required WidgetBuilder builder,
  bool slowMotion = false,
  bool opaque = true,
  int milliseconds = 500,
}) {
  final duration = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: slowMotion ? milliseconds * 5 : milliseconds);
  return PageRouteBuilder<void>(
    opaque: opaque,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, _, __) => builder(context),
    transitionsBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

class HeroSlowMotionTile extends StatelessWidget {
  const HeroSlowMotionTile({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        title: const Text('Chuyển động chậm'),
        subtitle: const Text('Làm chậm 5 lần để nhìn rõ đường bay'),
        value: value,
        onChanged: onChanged,
      );
}

class HeroSection extends StatelessWidget {
  const HeroSection(
      {super.key, required this.title, required this.description, required this.child});

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(description, style: textTheme.bodyMedium?.copyWith(height: 1.4)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class HeroDetailPage extends StatelessWidget {
  const HeroDetailPage({
    super.key,
    required this.title,
    required this.description,
    required this.child,
    this.delaysText = true,
    this.backgroundColor,
  });

  static const double topPadding = 72;

  final String title;
  final String description;
  final Widget child;

  /// Holds the text back until the Hero has nearly landed.
  final bool delaysText;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text(description, style: textTheme.bodyLarge?.copyWith(height: 1.5)),
      ],
    );
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, topPadding, 20, 40),
              children: [
                child,
                const SizedBox(height: 28),
                if (delaysText) HeroLateEntrance(child: text) else text,
              ],
            ),
          ),
          const HeroCloseButton(),
        ],
      ),
    );
  }
}

class HeroCloseButton extends StatelessWidget {
  const HeroCloseButton({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: IconButton.filled(
            tooltip: 'Đóng',
            style: IconButton.styleFrom(
              backgroundColor: Colors.black38,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      );
}

/// Every part scales with the box, so nothing jumps while the Hero changes size.
class HeroArtwork extends StatelessWidget {
  const HeroArtwork({
    super.key,
    required this.icon,
    required this.colors,
    required this.radius,
  });

  final IconData icon;
  final List<Color> colors;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: LayoutBuilder(
          builder: (_, constraints) {
            final side = constraints.biggest.shortestSide;
            return Stack(
              fit: StackFit.expand,
              children: [
                _bubble(const Alignment(1.4, -1.4), side * 0.9),
                _bubble(const Alignment(-1.5, 1.6), side * 0.7),
                Icon(icon, size: side * 0.4, color: Colors.white),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _bubble(Alignment alignment, double size) => Align(
        alignment: alignment,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white12),
        ),
      );
}

/// Fades and slides [child] in during the second half of the route transition.
class HeroLateEntrance extends StatelessWidget {
  const HeroLateEntrance({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = (ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation)
        .drive(CurveTween(curve: const Interval(0.45, 1, curve: Curves.easeOutCubic)));
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: animation.drive(Tween(begin: const Offset(0, 0.08), end: Offset.zero)),
        child: child,
      ),
    );
  }
}
