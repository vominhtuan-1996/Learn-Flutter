import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Âm thanh + rung dùng chung cho các dialog giao dịch / xác thực.
enum DialogSound {
  success('sound/tx_success.wav'),
  failed('sound/tx_failed.wav'),
  reward('sound/tx_reward.wav');

  const DialogSound(this.asset);

  /// Path relative to `assets/` (AudioPlayer's AssetSource prefix).
  final String asset;
}

enum DialogHaptic { light, medium, heavy, selection }

class DialogFeedback {
  DialogFeedback._();

  // ponytail: one shared player, created lazily — UI chimes never overlap meaningfully.
  static AudioPlayer? _player;

  /// Plays a chime; failures (no audio device) are ignored — sound is decoration.
  /// Widget tests should pass `enabled: false` (no audio plugin there).
  static Future<void> play(DialogSound sound, {bool enabled = true}) async {
    if (!enabled) return;
    try {
      final player = _player ??= AudioPlayer();
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.stop();
      await player.play(AssetSource(sound.asset), volume: 0.7);
    } catch (_) {}
  }

  static void haptic(DialogHaptic type, {bool enabled = true}) {
    if (!enabled) return;
    switch (type) {
      case DialogHaptic.light:
        HapticFeedback.lightImpact();
      case DialogHaptic.medium:
        HapticFeedback.mediumImpact();
      case DialogHaptic.heavy:
        HapticFeedback.heavyImpact();
      case DialogHaptic.selection:
        HapticFeedback.selectionClick();
    }
  }
}

/// `1250000.4` → `1.250.000` (VN thousand separator, no decimals).
String formatDialogAmount(num v) => v
    .round()
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

/// Card nền chung cho các dialog engine (OTP, swipe confirm, reward, biometric).
class DialogSurface extends StatelessWidget {
  const DialogSurface({
    super.key,
    required this.child,
    this.onClose,
    this.padding = const EdgeInsets.fromLTRB(24, 28, 24, 24),
  });

  final Widget child;

  /// Null → no close button.
  final VoidCallback? onClose;
  final EdgeInsets padding;

  static bool isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;
  static Color text(BuildContext c) =>
      isDark(c) ? Colors.white : const Color(0xFF0F172A);
  static Color muted(BuildContext c) =>
      isDark(c) ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Center(
      child: AnimatedPadding(
        // Lift above the keyboard (OTP).
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Material(
          color: dark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          elevation: 24,
          shadowColor: Colors.black45,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Padding(padding: padding, child: child),
              if (onClose != null)
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    onPressed: onClose,
                    tooltip: 'Đóng',
                    icon: Icon(Icons.close_rounded, color: muted(context)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
