import 'package:flutter/material.dart';
import 'package:learnflutter/app/theme/app_colors.dart';
import 'package:learnflutter/app/theme/app_text_style.dart';
import 'package:pinput/pinput.dart';

enum OtpInputStyle { box, underline }

/// OTP / PIN input on top of `pinput` (one hidden field instead of N TextFields):
/// paste works, and iOS/Android can autofill the code from SMS
/// (`AutofillHints.oneTimeCode` is pinput's default).
class OtpInput extends StatelessWidget {
  final int length;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanged;
  final bool obscure;
  final OtpInputStyle style;
  final TextEditingController? controller;
  final bool autofocus;

  const OtpInput({
    super.key,
    this.length = 6,
    this.onCompleted,
    this.onChanged,
    this.obscure = false,
    this.style = OtpInputStyle.box,
    this.controller,
    this.autofocus = false,
  });

  PinTheme _theme(Color border, {double width = 1, Color? fill}) {
    final text = AppTextStyles.textStyleManrope(
      AppColors.primaryText,
      20,
      FontWeight.w700,
    );
    if (style == OtpInputStyle.underline) {
      return PinTheme(
        width: 44,
        height: 52,
        textStyle: text,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: border, width: 2)),
        ),
      );
    }
    return PinTheme(
      width: 48,
      height: 56,
      textStyle: text,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: width),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Pinput(
      length: length,
      controller: controller,
      autofocus: autofocus,
      obscureText: obscure,
      onChanged: onChanged,
      onCompleted: onCompleted,
      defaultPinTheme: _theme(AppColors.lightGrey),
      focusedPinTheme: _theme(
        AppColors.primary,
        width: 2,
        fill: AppColors.primary.withValues(alpha: 0.05),
      ),
      submittedPinTheme: _theme(AppColors.primary.withValues(alpha: 0.6)),
      separatorBuilder: (_) => const SizedBox(width: 8),
    );
  }
}
