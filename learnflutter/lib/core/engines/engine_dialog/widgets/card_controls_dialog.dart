import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

class AppCardInfo {
  const AppCardInfo({
    required this.holder,
    required this.number,
    required this.expiry,
    required this.cvv,
    this.brand = 'VISA',
    this.colors = const [Color(0xFF1E3A8A), Color(0xFF7C3AED)],
  });

  final String holder;

  /// Số thẻ đầy đủ — chỉ hiện sau khi xác thực.
  final String number;

  /// `MM/YY`.
  final String expiry;
  final String cvv;
  final String brand;
  final List<Color> colors;
}

class AppCardSettings {
  const AppCardSettings({required this.frozen, required this.limit});

  final bool frozen;
  final int limit;
}

/// `4111111111111111` → `•••• •••• •••• 1111`.
String maskCardNumber(String number) {
  final d = number.replaceAll(RegExp(r'\D'), '');
  if (d.length < 4) return d;
  return '•••• •••• •••• ${d.substring(d.length - 4)}';
}

/// `4111111111111111` → `4111 1111 1111 1111`.
String groupCardNumber(String number) {
  final d = number.replaceAll(RegExp(r'\D'), '');
  return [
    for (var i = 0; i < d.length; i += 4)
      d.substring(i, math.min(i + 4, d.length))
  ].join(' ');
}

/// Dialog quản lý thẻ:
/// - Thẻ lật 3D (chạm thẻ / "Xem CVV") — mặt sau có dải từ + CVV.
/// - "Hiện số thẻ" gọi [authenticate] trước, số hiện ra kiểu xáo chữ rồi tự ẩn sau [revealFor].
/// - Khoá thẻ tạm thời: lớp băng giá phủ lên thẻ; hạn mức chi tiêu bằng slider.
///
/// Trả về cài đặt mới khi bấm "Lưu", hoặc `null` khi đóng.
class AppCardControlsDialog extends StatefulWidget {
  const AppCardControlsDialog({
    super.key,
    required this.card,
    this.frozen = false,
    this.limit = 10000000,
    this.maxLimit = 50000000,
    this.spentThisMonth,
    this.authenticate,
    this.revealFor = const Duration(seconds: 10),
    this.currency = '₫',
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  });

  final AppCardInfo card;
  final bool frozen;
  final int limit;
  final int maxLimit;
  final int? spentThisMonth;

  /// Xác thực trước khi lộ số thẻ / CVV (vd [AppDialogEngine.showBiometric]).
  /// Null → hiện ngay (chỉ nên dùng cho demo).
  final Future<bool> Function()? authenticate;
  final Duration revealFor;
  final String currency;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppCardControlsDialog> createState() => _AppCardControlsDialogState();
}

class _AppCardControlsDialogState extends State<AppCardControlsDialog>
    with TickerProviderStateMixin {
  static const _step = 500000;

  late bool _frozen = widget.frozen;
  late int _limit = widget.limit;
  bool _revealed = false;
  Timer? _hideTimer;

  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final AnimationController _frost = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: widget.frozen ? 1 : 0,
  );

  /// Digit scramble: 0 → 1 settles digits left to right.
  late final AnimationController _scramble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  final _rnd = math.Random();

  bool get _changed => _frozen != widget.frozen || _limit != widget.limit;

  @override
  void dispose() {
    _hideTimer?.cancel();
    _flip.dispose();
    _frost.dispose();
    _scramble.dispose();
    super.dispose();
  }

  Future<bool> _auth() async {
    if (widget.authenticate == null) return true;
    try {
      return await widget.authenticate!();
    } catch (_) {
      return false;
    }
  }

  Future<void> _toggleReveal() async {
    if (_revealed) {
      _hide();
      return;
    }
    if (!await _auth() || !mounted) return;
    DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
    setState(() => _revealed = true);
    if (MediaQuery.of(context).disableAnimations) {
      _scramble.value = 1;
    } else {
      _scramble.forward(from: 0);
    }
    _hideTimer?.cancel();
    _hideTimer = Timer(widget.revealFor, _hide);
  }

  void _hide() {
    _hideTimer?.cancel();
    if (!mounted) return;
    setState(() => _revealed = false);
    if (_flip.value > 0.5) _flip.reverse();
  }

  Future<void> _flipCard() async {
    if (_flip.value < 0.5) {
      // CVV is sensitive — same gate as the number.
      if (!_revealed && !await _auth()) return;
      if (!mounted) return;
      if (!_revealed) {
        setState(() => _revealed = true);
        _scramble.value = 1;
        _hideTimer?.cancel();
        _hideTimer = Timer(widget.revealFor, _hide);
      }
      _flip.forward();
    } else {
      _flip.reverse();
    }
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
  }

  void _setFrozen(bool v) {
    setState(() => _frozen = v);
    DialogFeedback.haptic(v ? DialogHaptic.heavy : DialogHaptic.medium,
        enabled: widget.haptics);
    if (MediaQuery.of(context).disableAnimations) {
      _frost.value = v ? 1 : 0;
    } else {
      v ? _frost.forward() : _frost.reverse();
    }
  }

  void _copyNumber() {
    Clipboard.setData(
        ClipboardData(text: widget.card.number.replaceAll(RegExp(r'\D'), '')));
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Đã sao chép số thẻ')),
    );
  }

  String get _shownNumber {
    if (!_revealed) return maskCardNumber(widget.card.number);
    final full = groupCardNumber(widget.card.number);
    // Characters left of the sweep are real; the rest flicker random digits.
    final settled = (_scramble.value * full.length).floor();
    return String.fromCharCodes([
      for (var i = 0; i < full.length; i++)
        full[i] == ' ' || i < settled
            ? full.codeUnitAt(i)
            : 48 + _rnd.nextInt(10),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final spent = widget.spentThisMonth;

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Quản lý thẻ',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700, color: text),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _flipCard,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_flip, _frost, _scramble]),
                  builder: (_, __) {
                    final angle =
                        Curves.easeInOutCubic.transform(_flip.value) * math.pi;
                    final showBack = angle > math.pi / 2;
                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateY(angle),
                      child: AspectRatio(
                        aspectRatio: 1.586, // ISO/IEC 7810 ID-1
                        child: showBack
                            // Counter-rotate so the back isn't mirrored.
                            ? Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()..rotateY(math.pi),
                                child: _back(),
                              )
                            : _front(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _toggleReveal,
                      icon: Icon(
                          _revealed
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: 18),
                      label: Text(_revealed ? 'Ẩn số thẻ' : 'Hiện số thẻ'),
                      style: _outlined(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _flipCard,
                      icon: const Icon(Icons.flip_rounded, size: 18),
                      label: const Text('Xem CVV'),
                      style: _outlined(),
                    ),
                  ),
                ],
              ),
              if (_revealed)
                TextButton.icon(
                  onPressed: _copyNumber,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Sao chép số thẻ'),
                ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: muted.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SwitchListTile(
                  value: _frozen,
                  onChanged: _setFrozen,
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(Icons.ac_unit_rounded,
                      color: _frozen ? const Color(0xFF0EA5E9) : muted),
                  title: Text('Khoá thẻ tạm thời',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, color: text)),
                  subtitle: Text(
                    _frozen
                        ? 'Mọi giao dịch bằng thẻ sẽ bị từ chối'
                        : 'Thẻ đang hoạt động',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                decoration: BoxDecoration(
                  color: muted.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Hạn mức chi tiêu/tháng',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, color: text)),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${formatDialogAmount(_limit)} ${widget.currency}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: widget.accentColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _limit
                          .toDouble()
                          .clamp(0, widget.maxLimit.toDouble()),
                      max: widget.maxLimit.toDouble(),
                      divisions: widget.maxLimit ~/ _step,
                      activeColor: widget.accentColor,
                      semanticFormatterCallback: (v) =>
                          '${formatDialogAmount(v.round())} ${widget.currency}',
                      onChanged: (v) => setState(() => _limit = v.round()),
                      onChangeEnd: (_) => DialogFeedback.haptic(
                          DialogHaptic.selection,
                          enabled: widget.haptics),
                    ),
                    if (spent != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: _limit == 0
                              ? 1
                              : (spent / _limit).clamp(0.0, 1.0),
                          minHeight: 6,
                          color: spent > _limit
                              ? const Color(0xFFDC2626)
                              : widget.accentColor,
                          backgroundColor:
                              widget.accentColor.withValues(alpha: 0.12),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        spent > _limit
                            ? 'Đã chi ${formatDialogAmount(spent)} — vượt hạn mức mới'
                            : 'Đã chi ${formatDialogAmount(spent)} • còn ${formatDialogAmount(_limit - spent)} ${widget.currency}',
                        style: TextStyle(
                          fontSize: 12,
                          color:
                              spent > _limit ? const Color(0xFFDC2626) : muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _changed
                    ? () => Navigator.of(context)
                        .pop(AppCardSettings(frozen: _frozen, limit: _limit))
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: widget.accentColor,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Lưu thay đổi',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ButtonStyle _outlined() => OutlinedButton.styleFrom(
        foregroundColor: widget.accentColor,
        side: BorderSide(color: widget.accentColor.withValues(alpha: 0.5)),
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );

  Widget _cardShell({required Widget child}) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.card.colors,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.card.colors.last.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: child,
      );

  Widget _front() {
    final frost = _frost.value;
    final card = _cardShell(
      child: Stack(
        children: [
          // Decorative circles.
          Positioned(
            right: -40,
            top: -40,
            child: _blob(160, 0.12),
          ),
          Positioned(left: -30, bottom: -50, child: _blob(140, 0.08)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFDE68A), Color(0xFFD97706)],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.contactless_rounded,
                        color: Colors.white70),
                    const Spacer(),
                    Text(
                      widget.card.brand,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _shownNumber,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.card.holder.toUpperCase(),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Text(
                      widget.card.expiry,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (frost <= 0) return card;
    // Frozen: card blurs slightly under an icy layer with crystals.
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter:
              ui.ImageFilter.blur(sigmaX: 2.5 * frost, sigmaY: 2.5 * frost),
          child: card,
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: CustomPaint(painter: _FrostPainter(frost)),
        ),
        Center(
          child: Opacity(
            opacity: frost,
            child: Transform.scale(
              scale: 0.6 + 0.4 * Curves.easeOutBack.transform(frost),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.ac_unit_rounded,
                        color: Color(0xFF0284C7), size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Thẻ đang tạm khoá',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0369A1)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _back() => _cardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 22),
            Container(height: 40, color: Colors.black87),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 64,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _revealed ? widget.card.cvv : '•••',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: 2,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: Text(
                'CVV dùng cho thanh toán trực tuyến. Không chia sẻ cho bất kỳ ai.',
                style: TextStyle(color: Colors.white70, fontSize: 10.5),
              ),
            ),
          ],
        ),
      );

  Widget _blob(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
        ),
      );
}

/// Icy tint + frost crystals growing in from the edges.
class _FrostPainter extends CustomPainter {
  _FrostPainter(this.t);

  final double t;

  static final _rnd = math.Random(21);
  static final _crystals = List.generate(
    26,
    (_) => (
      x: _rnd.nextDouble(),
      y: _rnd.nextDouble(),
      size: 6 + _rnd.nextDouble() * 12,
      rot: _rnd.nextDouble() * math.pi,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 1.0,
          colors: [
            const Color(0xFFE0F2FE).withValues(alpha: 0.25 * t),
            const Color(0xFFBAE6FD).withValues(alpha: 0.7 * t),
          ],
        ).createShader(rect),
    );
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.75 * t)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (final c in _crystals) {
      // Edge crystals appear first.
      final edge = math.min(math.min(c.x, 1 - c.x), math.min(c.y, 1 - c.y));
      final local = ((t - edge * 1.2) / 0.6).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final center = Offset(c.x * size.width, c.y * size.height);
      final s = c.size * local;
      for (var k = 0; k < 3; k++) {
        final a = c.rot + k * math.pi / 3;
        final d = Offset(math.cos(a), math.sin(a)) * s / 2;
        canvas.drawLine(center - d, center + d, p);
      }
    }
  }

  @override
  bool shouldRepaint(_FrostPainter old) => old.t != t;
}
