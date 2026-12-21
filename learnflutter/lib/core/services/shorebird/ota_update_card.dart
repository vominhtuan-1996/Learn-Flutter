import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'ota_progress.dart';
import 'ota_reload_screen.dart';
import 'shorebird_service.dart';

ScaffoldMessengerState? _shownOn;

/// Floating card that follows the patch download. Does not block the app.
void showOtaUpdateCard(
  BuildContext context, {
  ValueListenable<OtaPhase>? phase,
  Future<bool> Function()? onRestart,
}) {
  final messenger = ScaffoldMessenger.of(context);
  if (identical(_shownOn, messenger)) return;
  _shownOn = messenger;
  final navigator = Navigator.of(context, rootNavigator: true);
  messenger
      .showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.surface,
        duration: const Duration(days: 1),
        padding: const EdgeInsets.all(16),
        content: OtaUpdateCard(
          phase: phase ?? ShorebirdService.instance.phase,
          onClose: messenger.hideCurrentSnackBar,
          onRestart: () {
            messenger.hideCurrentSnackBar();
            navigator.push(OtaReloadScreen.route(
                onRestart ?? ShorebirdService.instance.restart));
          },
        ),
      ))
      .closed
      .whenComplete(() => _shownOn = null);
}

class OtaUpdateCard extends StatefulWidget {
  const OtaUpdateCard({
    super.key,
    required this.phase,
    required this.onRestart,
    required this.onClose,
  });

  final ValueListenable<OtaPhase> phase;
  final VoidCallback onRestart;
  final VoidCallback onClose;

  @override
  State<OtaUpdateCard> createState() => _OtaUpdateCardState();
}

class _OtaUpdateCardState extends State<OtaUpdateCard> {
  @override
  void initState() {
    super.initState();
    widget.phase.addListener(_closeWhenIdle);
  }

  @override
  void dispose() {
    widget.phase.removeListener(_closeWhenIdle);
    super.dispose();
  }

  void _closeWhenIdle() {
    if (widget.phase.value == OtaPhase.idle) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    return OtaProgress(
      phase: widget.phase,
      color: Theme.of(context).colorScheme.onSurface,
      footer: OverflowBar(
        alignment: MainAxisAlignment.end,
        spacing: 8,
        children: [
          TextButton(onPressed: widget.onClose, child: const Text('Để sau')),
          FilledButton(
              onPressed: widget.onRestart, child: const Text('Khởi động lại')),
        ],
      ),
    );
  }
}
