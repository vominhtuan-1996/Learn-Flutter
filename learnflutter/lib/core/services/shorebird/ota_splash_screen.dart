import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'ota_progress.dart';
import 'ota_reload_screen.dart';
import 'shorebird_service.dart';

/// First screen. Fetches a new patch before the app opens, so the user is not
/// interrupted later. Every wait has a limit: a slow or missing network must
/// never keep the user out of the app.
class OtaSplashScreen extends StatefulWidget {
  const OtaSplashScreen({
    super.key,
    required this.onDone,
    this.service,
    this.onRestart,
  });

  static const Duration minimum = Duration(milliseconds: 1200);
  static const Duration checkLimit = Duration(seconds: 4);
  static const Duration downloadLimit = Duration(seconds: 20);

  /// Opens the app. Called once.
  final VoidCallback onDone;
  final ShorebirdService? service;
  final Future<bool> Function()? onRestart;

  @override
  State<OtaSplashScreen> createState() => _OtaSplashScreenState();
}

class _OtaSplashScreenState extends State<OtaSplashScreen>
    with SingleTickerProviderStateMixin {
  late final ShorebirdService _service =
      widget.service ?? ShorebirdService.instance;
  late final AnimationController _logo = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
    ..forward();
  bool _askToRestart = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _logo.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final (result, _) = await (
      _waitForPatch(),
      Future<void>.delayed(OtaSplashScreen.minimum)
    ).wait;
    if (!mounted) return;
    if (result != OtaResult.readyToRestart) return widget.onDone();

    await Future<void>.delayed(OtaProgress.finishDuration);
    if (!mounted) return;
    // iOS cannot reopen the app by itself. Closing it unasked right after the
    // user opened it would look like a crash.
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      setState(() => _askToRestart = true);
    } else if (await _service.claimAutoRestart()) {
      await _restart();
    } else if (mounted) {
      widget.onDone();
    }
  }

  /// Null if a limit was reached. The download then continues in the background.
  Future<OtaResult?> _waitForPatch() {
    final check = _service.checkUpdate().then<OtaResult?>((result) => result);
    return check.timeout(
      OtaSplashScreen.checkLimit,
      onTimeout: () => _service.phase.value == OtaPhase.idle
          ? null
          : check.timeout(OtaSplashScreen.downloadLimit, onTimeout: () => null),
    );
  }

  Future<void> _restart() async {
    if (!mounted) return;
    // Only returns if the restart was refused and the user closed the screen.
    await Navigator.of(context)
        .push(OtaReloadScreen.route(widget.onRestart ?? _service.restart));
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final entrance = CurvedAnimation(parent: _logo, curve: Curves.easeOutBack);
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FadeTransition(
                    opacity: _logo,
                    child: ScaleTransition(
                      scale:
                          Tween<double>(begin: 0.8, end: 1).animate(entrance),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: Image.asset('assets/app_icon/icon.png',
                                width: 120, height: 120),
                          ),
                          const SizedBox(height: 20),
                          Text('Flutter StoryBook',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(color: colors.onSurface)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 128,
                child: ValueListenableBuilder<OtaPhase>(
                  valueListenable: _service.phase,
                  builder: (context, phase, _) => phase == OtaPhase.idle
                      ? const SizedBox.shrink()
                      : OtaProgress(
                          phase: _service.phase, color: colors.onSurface),
                ),
              ),
              SizedBox(
                height: 48,
                child: _askToRestart
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                              onPressed: widget.onDone,
                              child: const Text('Để sau')),
                          const SizedBox(width: 8),
                          FilledButton(
                              onPressed: _restart,
                              child: const Text('Khởi động lại')),
                        ],
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
