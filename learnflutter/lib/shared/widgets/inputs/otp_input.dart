import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/app/theme/app_colors.dart';
import 'package:learnflutter/app/theme/app_text_style.dart';
import 'package:learnflutter/shared/widgets/inputs/otp_effects.dart';
import 'package:pinput/pinput.dart';

export 'package:learnflutter/shared/widgets/inputs/otp_effects.dart'
    show OtpEntry, OtpErrorEffect, OtpSuccessEffect, OtpVerifyEffect;

enum OtpInputStyle { box, underline, circle, filled }

/// What the code is going through. Each change plays its own motion.
enum OtpStatus {
  editing,

  /// Plays [OtpInput.verifyEffect] over and over. Takes no input.
  verifying,

  /// Turns green and plays [OtpInput.successEffect]. Takes no input.
  success,

  /// Turns red and plays [OtpInput.errorEffect]. Typing is still possible.
  error,
}

/// OTP / PIN input on top of `pinput` (one hidden field instead of N TextFields):
/// paste works, and iOS/Android can autofill the code from SMS
/// (`AutofillHints.oneTimeCode` is pinput's default).
///
/// It shrinks to the width it is given, so long codes fit small phones.
class OtpInput extends StatefulWidget {
  final int length;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanged;
  final bool obscure;
  final OtpInputStyle style;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final OtpStatus status;

  final OtpEntry entry;
  final OtpVerifyEffect verifyEffect;
  final OtpSuccessEffect successEffect;
  final OtpErrorEffect errorEffect;

  /// With [obscure]: shows each character for a moment before it is hidden.
  final bool peek;

  /// A soft light around the cell that is next.
  final bool glow;

  /// A ring spreads from a cell when a character lands in it.
  final bool ripple;

  /// A light tap for every character.
  final bool hapticOnType;

  /// Turn off to type with a keypad of your own, through [controller].
  final bool useNativeKeyboard;

  /// Puts a dash after every [groupSize] cells, as in 123-456. 0 for none.
  final int groupSize;

  /// Takes letters too, in capitals.
  final bool allowLetters;
  final Color accent;

  const OtpInput({
    super.key,
    this.length = 6,
    this.onCompleted,
    this.onChanged,
    this.obscure = false,
    this.style = OtpInputStyle.box,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.status = OtpStatus.editing,
    this.entry = OtpEntry.pop,
    this.verifyEffect = OtpVerifyEffect.pulse,
    this.successEffect = OtpSuccessEffect.pop,
    this.errorEffect = OtpErrorEffect.shake,
    this.peek = false,
    this.glow = false,
    this.ripple = false,
    this.hapticOnType = false,
    this.useNativeKeyboard = true,
    this.groupSize = 0,
    this.allowLetters = false,
    this.accent = AppColors.primary,
  });

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> with SingleTickerProviderStateMixin {
  static const _success = Color(0xFF16A34A);
  static const _error = Color(0xFFDC2626);

  late final _motion = AnimationController(vsync: this);
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(OtpInput old) {
    super.didUpdateWidget(old);
    if (old.status == widget.status) return;
    if (widget.status == OtpStatus.error) HapticFeedback.heavyImpact();
    if (widget.status == OtpStatus.success) HapticFeedback.mediumImpact();
    _motion.value = 0;
    _play();
  }

  @override
  void dispose() {
    _motion.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _play() {
    if (widget.status == OtpStatus.editing || MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 0;
    } else if (widget.status == OtpStatus.verifying) {
      _motion.repeat(period: const Duration(milliseconds: 1100));
    } else if (_motion.value == 0) {
      final milliseconds = widget.status == OtpStatus.error
          ? (widget.errorEffect == OtpErrorEffect.fall ? 800 : 500)
          : (widget.successEffect == OtpSuccessEffect.merge ? 1400 : 800);
      _motion.animateTo(1, duration: Duration(milliseconds: milliseconds));
    }
  }

  OtpPose _poseOf(int index) {
    final t = _motion.value;
    return switch (widget.status) {
      OtpStatus.editing => const OtpPose(),
      OtpStatus.verifying => verifyPose(widget.verifyEffect, index, widget.length, t),
      OtpStatus.success => successPose(widget.successEffect, index, widget.length, t),
      OtpStatus.error => errorPose(widget.errorEffect, index, widget.length, t),
    };
  }

  PinTheme _theme(Color border, {double width = 1, Color? fill}) {
    final text = AppTextStyles.textStyleManrope(
      Theme.of(context).colorScheme.onSurface,
      20,
      FontWeight.w700,
    );
    final style = widget.style;
    return PinTheme(
      width: style == OtpInputStyle.underline ? 44 : 48,
      height: switch (style) {
        OtpInputStyle.underline => 52,
        OtpInputStyle.circle => 48,
        _ => 56,
      },
      textStyle: text,
      decoration: switch (style) {
        OtpInputStyle.underline => BoxDecoration(
            border: Border(bottom: BorderSide(color: border, width: 2)),
          ),
        OtpInputStyle.circle => BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: Border.all(color: border, width: width),
          ),
        OtpInputStyle.filled => BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: Color.alphaBlend(border.withValues(alpha: 0.22), Theme.of(context).cardColor),
            border: Border.all(color: width > 1 ? border : Colors.transparent, width: width),
          ),
        OtpInputStyle.box => BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border, width: width),
          ),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final isSuccess = status == OtpStatus.success;
    final accent = isSuccess ? _success : widget.accent;
    final empty = _theme(AppColors.lightGrey);
    final focused = _theme(accent, width: 2, fill: accent.withValues(alpha: 0.05));
    final done = _theme(
      accent.withValues(alpha: isSuccess ? 1 : 0.6),
      width: isSuccess ? 2 : 1,
      fill: isSuccess ? accent.withValues(alpha: 0.1) : null,
    );
    final error = _theme(_error, width: 2, fill: _error.withValues(alpha: 0.06));

    final field = Pinput.builder(
      // Cells animate between decorations, but an underline cannot blend into a box.
      key: ValueKey(widget.style),
      length: widget.length,
      controller: widget.controller,
      focusNode: _focus,
      autofocus: widget.autofocus,
      readOnly: status == OtpStatus.verifying || isSuccess,
      forceErrorState: status == OtpStatus.error,
      useNativeKeyboard: widget.useNativeKeyboard,
      enableSuggestions: !widget.obscure,
      autofillHints: const [AutofillHints.oneTimeCode],
      hapticFeedbackType:
          widget.hapticOnType ? HapticFeedbackType.selectionClick : HapticFeedbackType.disabled,
      keyboardType: widget.allowLetters ? TextInputType.visiblePassword : TextInputType.number,
      textCapitalization:
          widget.allowLetters ? TextCapitalization.characters : TextCapitalization.none,
      inputFormatters: [
        if (widget.allowLetters) ...[
          FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
          TextInputFormatter.withFunction(
            (_, value) => value.copyWith(text: value.text.toUpperCase()),
          ),
        ] else
          FilteringTextInputFormatter.digitsOnly,
      ],
      onChanged: widget.onChanged,
      onCompleted: widget.onCompleted,
      separatorBuilder: _separator,
      builder: (_, cell) {
        final isNext = cell.type == PinItemStateType.focused && !isSuccess;
        return _OtpCell(
          key: ValueKey('otp-cell-${cell.index}'),
          value: cell.value,
          theme: switch (cell.type) {
            PinItemStateType.error => error,
            _ when isNext => focused,
            _ => cell.value.isEmpty ? empty : done,
          },
          accent: accent,
          hasCursor: isNext && cell.value.isEmpty,
          hasGlow: isNext && widget.glow,
          ripple: widget.ripple && !MediaQuery.disableAnimationsOf(context),
          obscure: widget.obscure,
          peek: widget.peek,
          entry: MediaQuery.disableAnimationsOf(context) ? OtpEntry.none : widget.entry,
          motion: _motion,
          pose: () => _poseOf(cell.index),
        );
      },
    );

    return CustomPaint(
      foregroundPainter: switch (widget.successEffect) {
        OtpSuccessEffect.sparks when isSuccess =>
          OtpSparksPainter(progress: _motion, color: accent),
        OtpSuccessEffect.merge when isSuccess => OtpCheckPainter(progress: _motion, color: accent),
        _ => null,
      },
      child: FittedBox(
        fit: BoxFit.scaleDown,
        // The custom cells leave the hidden field readable, so a secret code needs its own label.
        child: Semantics(
          container: widget.obscure,
          textField: widget.obscure ? true : null,
          obscured: widget.obscure ? true : null,
          label: widget.obscure ? 'Mã ${widget.length} ký tự' : null,
          onTap: widget.obscure ? _focus.requestFocus : null,
          child: ExcludeSemantics(excluding: widget.obscure, child: field),
        ),
      ),
    );
  }

  Widget _separator(int index) {
    final endsGroup = widget.groupSize > 0 && (index + 1) % widget.groupSize == 0;
    if (!endsGroup) return const SizedBox(width: 8);
    return const SizedBox(
      width: 24,
      child: Center(
        child: SizedBox(width: 10, height: 2, child: ColoredBox(color: AppColors.grey)),
      ),
    );
  }
}

class _OtpCell extends StatefulWidget {
  const _OtpCell({
    super.key,
    required this.value,
    required this.theme,
    required this.accent,
    required this.hasCursor,
    required this.hasGlow,
    required this.ripple,
    required this.obscure,
    required this.peek,
    required this.entry,
    required this.motion,
    required this.pose,
  });

  /// One character, or nothing.
  final String value;
  final PinTheme theme;
  final Color accent;
  final bool hasCursor;
  final bool hasGlow;
  final bool ripple;
  final bool obscure;
  final bool peek;
  final OtpEntry entry;
  final Animation<double> motion;
  final OtpPose Function() pose;

  @override
  State<_OtpCell> createState() => _OtpCellState();
}

class _OtpCellState extends State<_OtpCell> with SingleTickerProviderStateMixin {
  static const _peekFor = Duration(milliseconds: 700);

  late final _ripple =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  Timer? _peek;

  @override
  void didUpdateWidget(_OtpCell old) {
    super.didUpdateWidget(old);
    if (widget.ripple && widget.value.isNotEmpty && old.value != widget.value) {
      _ripple.forward(from: 0);
    }
    if (!widget.peek || !widget.obscure || widget.value.isEmpty) {
      _peek?.cancel();
    } else if (old.value != widget.value) {
      _peek?.cancel();
      _peek = Timer(_peekFor, () => setState(() {}));
    }
  }

  @override
  void dispose() {
    _peek?.cancel();
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final isHidden = widget.obscure && !(_peek?.isActive ?? false);
    final shown = widget.value.isNotEmpty && isHidden ? '•' : widget.value;
    final decoration = theme.decoration!;
    return AnimatedBuilder(
      animation: widget.motion,
      builder: (_, child) {
        final pose = widget.pose();
        // Always the same widgets, so that a character does not start over halfway.
        return Opacity(
          opacity: pose.opacity,
          child: Transform(
            alignment: Alignment.center,
            transform: pose.matrix,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                shape: decoration.shape,
                borderRadius: decoration.borderRadius,
                color: widget.accent.withValues(alpha: 0.4 * pose.light),
              ),
              child: CustomPaint(
                painter: OtpRipplePainter(
                  progress: _ripple,
                  color: widget.accent,
                  shape: decoration,
                ),
                foregroundPainter: pose.orbit == null
                    ? null
                    : OtpOrbitPainter(turn: pose.orbit!, color: widget.accent, shape: decoration),
                child: child,
              ),
            ),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: theme.width,
        height: theme.height,
        alignment: Alignment.center,
        decoration: decoration.copyWith(
          boxShadow: [
            BoxShadow(
              color: widget.accent.withValues(alpha: widget.hasGlow ? 0.45 : 0),
              blurRadius: widget.hasGlow ? 14 : 0,
              blurStyle: BlurStyle.outer, // The cell is see-through; keep its inside clean.
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: Duration(
            milliseconds: switch (widget.entry) {
              OtpEntry.none => 0,
              OtpEntry.drop || OtpEntry.scramble => 420,
              _ => 240,
            },
          ),
          reverseDuration: const Duration(milliseconds: 120),
          transitionBuilder: (child, animation) =>
              otpEntryTransition(widget.entry, child, animation),
          child: widget.hasCursor
              ? _Cursor(key: const ValueKey('cursor'), color: widget.accent)
              : Text(shown, key: ValueKey(shown), style: theme.textStyle),
        ),
      ),
    );
  }
}

class _Cursor extends StatefulWidget {
  const _Cursor({super.key, required this.color});

  final Color color;

  @override
  State<_Cursor> createState() => _CursorState();
}

class _CursorState extends State<_Cursor> with SingleTickerProviderStateMixin {
  late final _blink =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 550), value: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _blink.value = 1;
    } else if (!_blink.isAnimating) {
      _blink.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _blink,
        child: SizedBox(width: 2, height: 24, child: ColoredBox(color: widget.color)),
      );
}
