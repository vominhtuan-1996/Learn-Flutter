import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';
import 'package:pinput/pinput.dart';

/// Dialog nhập OTP / PIN trước khi giao dịch.
/// - Ô nhập nảy khi focus, sai → rung lắc + đỏ + xoá, đúng → các ô chuyển xanh, chime rồi đóng.
/// - Đếm ngược gửi lại mã, khoá sau [maxAttempts] lần sai.
///
/// Trả về `true` khi xác thực thành công, `false` khi huỷ / bị khoá.
class AppOtpDialog extends StatefulWidget {
  const AppOtpDialog({
    super.key,
    required this.onVerify,
    this.title = 'Xác thực OTP',
    this.subtitle,
    this.length = 6,
    this.obscure = false,
    this.onResend,
    this.resendAfter = const Duration(seconds: 60),
    this.maxAttempts = 5,
    this.accentColor = const Color(0xFF2563EB),
    this.playSound = true,
    this.haptics = true,
  });

  /// Kiểm tra mã — `true` hợp lệ. Exception được tính là sai mã.
  final Future<bool> Function(String code) onVerify;
  final String title;

  /// Vd `Mã OTP đã gửi tới số ***789`.
  final String? subtitle;
  final int length;

  /// PIN mode: hiện chấm thay vì số.
  final bool obscure;

  /// Null → ẩn "Gửi lại mã".
  final Future<void> Function()? onResend;
  final Duration resendAfter;
  final int maxAttempts;
  final Color accentColor;
  final bool playSound;
  final bool haptics;

  @override
  State<AppOtpDialog> createState() => _AppOtpDialogState();
}

class _AppOtpDialogState extends State<AppOtpDialog> {
  static const _error = Color(0xFFDC2626);
  static const _success = Color(0xFF16A34A);

  final _controller = TextEditingController();
  final _focus = FocusNode();

  bool _verifying = false;
  bool _verified = false;
  int _failures = 0;
  String? _errorText;
  Timer? _resendTimer;
  int _resendLeft = 0;

  bool get _locked => _failures >= widget.maxAttempts;

  @override
  void initState() {
    super.initState();
    _startResendCountdown();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startResendCountdown() {
    if (widget.onResend == null) return;
    _resendTimer?.cancel();
    setState(() => _resendLeft = widget.resendAfter.inSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _resendLeft--);
      if (_resendLeft <= 0) t.cancel();
    });
  }

  Future<void> _resend() async {
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    _controller.clear();
    setState(() => _errorText = null);
    _startResendCountdown();
    await widget.onResend?.call();
  }

  Future<void> _verify(String code) async {
    if (_verifying || _locked) return;
    setState(() {
      _verifying = true;
      _errorText = null;
    });
    bool ok;
    try {
      ok = await widget.onVerify(code);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;

    if (ok) {
      setState(() {
        _verifying = false;
        _verified = true;
      });
      DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
      DialogFeedback.play(DialogSound.success, enabled: widget.playSound);
      // Let the green state + chime register before closing.
      await Future.delayed(Duration(milliseconds: 450 + widget.length * 60));
      if (mounted) Navigator.of(context).pop(true);
      return;
    }

    _failures++;
    DialogFeedback.haptic(DialogHaptic.heavy, enabled: widget.haptics);
    setState(() {
      _verifying = false;
      _errorText = _locked
          ? 'Bạn đã nhập sai quá ${widget.maxAttempts} lần. Vui lòng thử lại sau.'
          : 'Mã không đúng. Còn ${widget.maxAttempts - _failures} lần thử.';
    });
    _controller.clear();
    if (!_locked) _focus.requestFocus();
  }

  PinTheme _theme(Color border, {Color? fill, double width = 1.4}) {
    final dark = DialogSurface.isDark(context);
    return PinTheme(
      width: 46,
      height: 54,
      textStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: DialogSurface.text(context),
      ),
      decoration: BoxDecoration(
        color:
            fill ?? (dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: width),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = DialogSurface.muted(context);
    final accent = _verified ? _success : widget.accentColor;
    final base = _theme(muted.withValues(alpha: 0.3));

    Widget pin = Pinput(
      length: widget.length,
      controller: _controller,
      focusNode: _focus,
      autofocus: true,
      obscureText: widget.obscure,
      enabled: !_locked && !_verified,
      readOnly: _verifying,
      forceErrorState: _errorText != null,
      onCompleted: _verify,
      onChanged: (v) {
        // Only a new keystroke clears the error — not our own clear() after a miss.
        if (v.isNotEmpty && _errorText != null && !_locked) {
          setState(() => _errorText = null);
        }
      },
      pinAnimationType: PinAnimationType.scale,
      defaultPinTheme: base,
      focusedPinTheme: _theme(accent, width: 2).copyWith(
        decoration: _theme(accent, width: 2).decoration!.copyWith(
          boxShadow: [
            BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 12),
          ],
        ),
      ),
      submittedPinTheme: _theme(accent.withValues(alpha: 0.6)),
      errorPinTheme: _theme(_error, fill: _error.withValues(alpha: 0.06)),
      disabledPinTheme: _verified
          ? _theme(_success, fill: _success.withValues(alpha: 0.1), width: 2)
          : base,
    );
    // Wrong code → shake (re-keyed per failure so it replays).
    if (_failures > 0 && !_verified) {
      pin = pin.animate(key: ValueKey(_failures)).shakeX(hz: 6, amount: 8);
    }

    return DialogSurface(
      onClose: _verifying ? null : () => Navigator.of(context).pop(false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.12),
            ),
            child: Icon(
              _verified
                  ? Icons.verified_rounded
                  : widget.obscure
                      ? Icons.lock_rounded
                      : Icons.sms_rounded,
              color: accent,
              size: 30,
            ),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scaleXY(begin: 1, end: _verified ? 1 : 1.06, duration: 900.ms),
          const SizedBox(height: 16),
          Text(
            widget.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: DialogSurface.text(context),
            ),
          ),
          if (widget.subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              widget.subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: muted),
            ),
          ],
          const SizedBox(height: 22),
          FittedBox(child: pin),
          const SizedBox(height: 14),
          SizedBox(
            height: 40,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _verifying
                  ? SizedBox.square(
                      key: const ValueKey('loading'),
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: widget.accentColor,
                      ),
                    )
                  : _errorText != null
                      ? Text(
                          _errorText!,
                          key: ValueKey(_errorText),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, color: _error),
                        )
                      : _resendRow(muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resendRow(Color muted) {
    if (widget.onResend == null || _verified) {
      return const SizedBox.shrink(key: ValueKey('none'));
    }
    if (_resendLeft > 0) {
      return Text(
        'Gửi lại mã sau ${_resendLeft}s',
        key: const ValueKey('countdown'),
        style: TextStyle(fontSize: 13, color: muted),
      );
    }
    return TextButton(
      key: const ValueKey('resend'),
      onPressed: _resend,
      child: Text(
        'Gửi lại mã',
        style: TextStyle(
          color: widget.accentColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
