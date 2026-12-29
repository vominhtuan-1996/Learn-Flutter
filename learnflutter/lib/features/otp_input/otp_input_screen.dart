import 'dart:async';

import 'package:flutter/material.dart';
import 'package:learnflutter/features/otp_input/otp_keypad.dart';
import 'package:learnflutter/features/otp_input/otp_value_bar.dart';
import 'package:learnflutter/shared/widgets/inputs/otp_input.dart';
import 'package:pinput/pinput.dart' show PinputControllerExt;

/// [OtpInput] with every option, checked against a made-up code.
class OtpInputScreen extends StatefulWidget {
  const OtpInputScreen({super.key});

  static const maxAttempts = 3;
  static const resendAfter = 30;

  @override
  State<OtpInputScreen> createState() => _OtpInputScreenState();
}

class _OtpInputScreenState extends State<OtpInputScreen> {
  static const _styles = {
    OtpInputStyle.box: 'Ô vuông',
    OtpInputStyle.underline: 'Gạch chân',
    OtpInputStyle.circle: 'Tròn',
    OtpInputStyle.filled: 'Nền màu',
  };
  static const _entries = {
    OtpEntry.pop: 'Phóng to',
    OtpEntry.slide: 'Trượt',
    OtpEntry.flip: 'Lật',
    OtpEntry.drop: 'Rơi xuống',
    OtpEntry.blur: 'Mờ nhoè',
    OtpEntry.spin: 'Xoay',
    OtpEntry.scramble: 'Giải mã',
    OtpEntry.fade: 'Mờ dần',
    OtpEntry.none: 'Không',
  };
  static const _verifyEffects = {
    OtpVerifyEffect.pulse: 'Nhấp nháy',
    OtpVerifyEffect.wave: 'Gợn sóng',
    OtpVerifyEffect.scan: 'Quét sáng',
    OtpVerifyEffect.orbit: 'Viền chạy',
  };
  static const _successEffects = {
    OtpSuccessEffect.pop: 'Nảy lên',
    OtpSuccessEffect.wave: 'Sóng lan',
    OtpSuccessEffect.flip: 'Lật vòng',
    OtpSuccessEffect.sparks: 'Pháo hoa',
    OtpSuccessEffect.merge: 'Gộp thành dấu tích',
  };
  static const _errorEffects = {
    OtpErrorEffect.shake: 'Rung lắc',
    OtpErrorEffect.scatter: 'Văng ra',
    OtpErrorEffect.glitch: 'Nhiễu sóng',
    OtpErrorEffect.fall: 'Rơi rụng',
  };
  static final _accents = {
    const Color(0xFF2563EB): 'Xanh dương',
    const Color(0xFF8B5CF6): 'Tím',
    const Color(0xFFF97316): 'Cam',
    const Color(0xFFEC4899): 'Hồng',
  };

  final _controller = TextEditingController();
  final _focus = FocusNode();

  int _length = 6;
  OtpInputStyle _style = OtpInputStyle.box;
  OtpEntry _entry = OtpEntry.pop;
  OtpVerifyEffect _verifyEffect = OtpVerifyEffect.pulse;
  OtpSuccessEffect _successEffect = OtpSuccessEffect.pop;
  OtpErrorEffect _errorEffect = OtpErrorEffect.shake;
  Color _accent = _accents.keys.first;
  bool _obscure = false;
  bool _grouped = false;
  bool _letters = false;
  bool _peek = false;
  bool _glow = false;
  bool _ripple = false;
  bool _haptics = false;
  bool _keypad = false;
  bool _shuffled = false;
  bool _showsValue = true;

  /// An effect is only being shown: the code in the field is not to be checked.
  bool _isPreview = false;

  OtpStatus _status = OtpStatus.editing;
  int _failures = 0;
  int _resendLeft = OtpInputScreen.resendAfter;
  Timer? _countdown;

  /// Grows with each restart, so that work begun before it knows it is out of date.
  int _round = 0;

  String get _code => (_letters ? 'A1B2C3D4' : '12345678').substring(0, _length);
  bool get _isLocked => _failures >= OtpInputScreen.maxAttempts;
  bool get _isBusy => _status == OtpStatus.verifying || _status == OtpStatus.success;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdown?.cancel();
    _resendLeft = OtpInputScreen.resendAfter;
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _resendLeft--);
      if (_resendLeft == 0) timer.cancel();
    });
  }

  /// Back to an empty field, after [change].
  void _restart([VoidCallback? change]) {
    _round++;
    _isPreview = false;
    _controller.clear();
    setState(() {
      change?.call();
      _status = OtpStatus.editing;
      _failures = 0;
    });
  }

  Future<void> _verify(String code) async {
    if (_isBusy || _isLocked || _isPreview) return;
    final round = _round;
    setState(() => _status = OtpStatus.verifying);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted || round != _round) return;
    if (code == _code) {
      _focus.unfocus();
      setState(() => _status = OtpStatus.success);
      return;
    }
    setState(() {
      _status = OtpStatus.error;
      _failures++;
    });
    // The wrong code stays while it shakes.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted || round != _round) return;
    _controller.clear();
    _isLocked ? _focus.unfocus() : _focus.requestFocus();
  }

  /// Plays the effect of [status] once, on a full field, after [change].
  Future<void> _preview(OtpStatus status, VoidCallback change) async {
    _restart(change);
    final round = _round;
    _isPreview = true;
    _controller.setText(_code);
    setState(() => _status = status);
    // Long enough for the longest success effect.
    await Future<void>.delayed(Duration(milliseconds: status == OtpStatus.success ? 1500 : 1100));
    if (mounted && round == _round) _restart();
  }

  void _press(String key) {
    if (_isBusy || _isLocked || _isPreview) return;
    _focus.requestFocus();
    final code = _controller.text;
    if (key == OtpKeypad.erase) {
      if (code.isNotEmpty) _controller.setText(code.substring(0, code.length - 1));
    } else if (code.length < _length) {
      _controller.setText(code + key);
    }
  }

  /// Types [code] by itself, one character at a time.
  Future<void> _type(String code) async {
    final round = ++_round;
    _isPreview = false;
    _controller.clear();
    setState(() => _status = OtpStatus.editing);
    for (var i = 1; i <= code.length; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 140));
      if (!mounted || round != _round) return;
      _controller.setText(code.substring(0, i));
    }
  }

  void _onChanged(String code) {
    // The clear() after a miss must not wipe the message.
    if (code.isNotEmpty && !_isPreview && _status == OtpStatus.error) {
      setState(() => _status = OtpStatus.editing);
    }
  }

  (String, Color?) _message(ColorScheme colors) => switch (_status) {
        _ when _isPreview => ('Xem thử hiệu ứng', null),
        _ when _isLocked => (
            'Sai quá ${OtpInputScreen.maxAttempts} lần. Bấm Làm lại.',
            colors.error
          ),
        OtpStatus.verifying => ('Đang kiểm tra…', null),
        OtpStatus.success => ('Xác thực thành công', const Color(0xFF16A34A)),
        OtpStatus.error => (
            'Mã không đúng. Còn ${OtpInputScreen.maxAttempts - _failures} lần thử.',
            colors.error
          ),
        OtpStatus.editing => ('Mã đúng: $_code', null),
      };

  Widget _choices<T>(
          String title, Map<T, String> options, T selected, ValueChanged<T> onSelected) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              for (final MapEntry(:key, :value) in options.entries)
                ChoiceChip(
                  avatar: key is Color ? CircleAvatar(backgroundColor: key) : null,
                  label: Text(value),
                  selected: key == selected,
                  onSelected: (_) => onSelected(key),
                ),
            ],
          ),
        ],
      );

  Widget _switch(String title, bool value, ValueChanged<bool>? onChanged, {String? note}) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: note == null ? null : Text(note),
        value: value,
        onChanged: onChanged,
      );

  @override
  Widget build(BuildContext context) {
    final (message, color) = _message(Theme.of(context).colorScheme);
    return Scaffold(
      appBar: AppBar(title: const Text('Nhập OTP nâng cao')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Column(
                children: [
                  IgnorePointer(
                    ignoring: _isLocked,
                    child: OtpInput(
                      // Pinput keeps the text of its first length and formatters.
                      key: ValueKey((_length, _letters, _keypad)),
                      controller: _controller,
                      focusNode: _focus,
                      length: _length,
                      style: _style,
                      entry: _entry,
                      verifyEffect: _verifyEffect,
                      successEffect: _successEffect,
                      errorEffect: _errorEffect,
                      peek: _peek,
                      glow: _glow,
                      ripple: _ripple,
                      hapticOnType: _haptics,
                      useNativeKeyboard: !_keypad,
                      accent: _accent,
                      obscure: _obscure,
                      allowLetters: _letters,
                      groupSize: _grouped ? (_length.isEven ? _length ~/ 2 : 0) : 0,
                      status: _status,
                      onChanged: _onChanged,
                      onCompleted: _verify,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Semantics(
                      key: ValueKey(message),
                      liveRegion: true,
                      child: Text(message,
                          textAlign: TextAlign.center, style: TextStyle(color: color)),
                    ),
                  ),
                  TextButton(
                    onPressed: _resendLeft > 0 || _isBusy ? null : () => _restart(_startCountdown),
                    child: Text(_resendLeft > 0 ? 'Gửi lại mã sau ${_resendLeft}s' : 'Gửi lại mã'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed: _isBusy || _isLocked ? null : () => _type(_code),
                          child: const Text('Điền mã đúng'),
                        ),
                        FilledButton.tonal(
                          onPressed: _isBusy || _isLocked ? null : () => _type('0' * _length),
                          child: const Text('Điền mã sai'),
                        ),
                        OutlinedButton(onPressed: _restart, child: const Text('Làm lại')),
                      ],
                    ),
                    _choices('Kiểu ô', _styles, _style, (v) => setState(() => _style = v)),
                    _choices('Hiệu ứng nhập', _entries, _entry, (v) => setState(() => _entry = v)),
                    _choices('Khi đang kiểm tra', _verifyEffects, _verifyEffect,
                        (v) => _preview(OtpStatus.verifying, () => _verifyEffect = v)),
                    _choices('Khi đúng', _successEffects, _successEffect,
                        (v) => _preview(OtpStatus.success, () => _successEffect = v)),
                    _choices('Khi sai', _errorEffects, _errorEffect,
                        (v) => _preview(OtpStatus.error, () => _errorEffect = v)),
                    _choices('Số ký tự', const {4: '4', 5: '5', 6: '6', 8: '8'}, _length,
                        (v) => _restart(() => _length = v)),
                    _choices('Màu', _accents, _accent, (v) => setState(() => _accent = v)),
                    const SizedBox(height: 8),
                    _switch('Ẩn ký tự', _obscure, (v) => setState(() => _obscure = v)),
                    _switch('Hiện thoáng qua rồi mới ẩn', _peek,
                        _obscure ? (v) => setState(() => _peek = v) : null),
                    _switch('Ô đang nhập phát sáng', _glow, (v) => setState(() => _glow = v)),
                    _switch('Gợn vòng khi nhập', _ripple, (v) => setState(() => _ripple = v)),
                    _switch('Rung nhẹ khi nhập', _haptics, (v) => setState(() => _haptics = v)),
                    _switch('Chia đôi bằng gạch nối', _grouped,
                        _length.isEven ? (v) => setState(() => _grouped = v) : null,
                        note: 'Chỉ khi số ký tự chẵn'),
                    _switch('Cho nhập chữ cái', _letters,
                        _keypad ? null : (v) => _restart(() => _letters = v),
                        note: 'Không dùng cùng bàn phím riêng'),
                    _switch('Hiện mã trên bàn phím', _showsValue,
                        (v) => setState(() => _showsValue = v)),
                    _switch('Bàn phím riêng của app', _keypad, (v) {
                      _focus.unfocus();
                      _restart(() {
                        _keypad = v;
                        _letters = false;
                      });
                    }),
                    _switch('Xáo vị trí phím', _shuffled,
                        _keypad ? (v) => setState(() => _shuffled = v) : null,
                        note: 'Chống nhìn trộm; xáo lại sau mỗi lần sai'),
                  ],
                ),
              ),
            ),
            if (_showsValue)
              ListenableBuilder(
                listenable: Listenable.merge([_controller, _focus]),
                builder: (_, __) => _keypad || _focus.hasFocus
                    ? OtpValueBar(
                        value: _controller.text,
                        length: _length,
                        accent: _accent,
                        obscure: _obscure,
                        onDone: _keypad ? null : _focus.unfocus,
                      )
                    : const SizedBox.shrink(),
              ),
            if (_keypad)
              OtpKeypad(
                // Another round of attempts, another order.
                key: ValueKey((_shuffled, _failures)),
                isShuffled: _shuffled,
                onPressed: _isBusy || _isLocked ? null : _press,
              ),
          ],
        ),
      ),
    );
  }
}
