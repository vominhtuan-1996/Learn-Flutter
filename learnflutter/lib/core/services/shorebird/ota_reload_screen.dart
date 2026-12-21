import 'package:flutter/material.dart';

/// Covers the app with a growing circle, then restarts it to load the patch.
class OtaReloadScreen extends StatefulWidget {
  const OtaReloadScreen({super.key, required this.onRestart});

  /// Returns false if the platform refused to restart.
  final Future<bool> Function() onRestart;

  static const Duration duration = Duration(milliseconds: 1800);

  static Route<void> route(Future<bool> Function() onRestart) =>
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) => OtaReloadScreen(onRestart: onRestart),
      );

  @override
  State<OtaReloadScreen> createState() => _OtaReloadScreenState();
}

class _OtaReloadScreenState extends State<OtaReloadScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: OtaReloadScreen.duration);
  late final Animation<double> _reveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.45, curve: Curves.easeInOutCubic));
  late final Animation<double> _content =
      CurvedAnimation(parent: _controller, curve: const Interval(0.3, 0.6));
  late final Animation<double> _turns = Tween<double>(begin: 0, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic));
  bool _refused = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    // orCancel would throw if the screen goes away; the plain future just stops.
    await _controller.forward();
    final restarted = await widget.onRestart();
    if (mounted && !restarted) setState(() => _refused = true);
  }

  @override
  Widget build(BuildContext context) {
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final message = _refused
        ? 'Hãy đóng hẳn ứng dụng rồi mở lại để cập nhật.'
        : isIos
            ? 'Ứng dụng sẽ đóng.\nBấm vào thông báo để mở lại.'
            : 'Ứng dụng sẽ tự mở lại.';
    return PopScope(
      canPop: _refused,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _reveal,
          builder: (context, child) =>
              ClipPath(clipper: _CircleReveal(_reveal.value), child: child),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: FadeTransition(
              opacity: _content,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RotationTransition(
                      turns: _turns,
                      child: Icon(
                          _refused ? Icons.info_outline : Icons.autorenew,
                          size: 72,
                          color: Colors.white),
                    ),
                    const SizedBox(height: 24),
                    const Text('Đang áp dụng bản cập nhật',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white)),
                    if (_refused)
                      TextButton(
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Đóng'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Grows from the bottom centre, where the restart button is.
class _CircleReveal extends CustomClipper<Path> {
  const _CircleReveal(this.fraction);

  final double fraction;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width / 2, size.height);
    final full = (Offset.zero - center).distance;
    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: full * fraction));
  }

  @override
  bool shouldReclip(_CircleReveal oldClipper) =>
      oldClipper.fraction != fraction;
}
