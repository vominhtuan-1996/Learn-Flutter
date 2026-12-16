import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

class AppCurrency {
  const AppCurrency({
    required this.code,
    required this.name,
    required this.flag,
    required this.rateToVnd,
  });

  final String code;
  final String name;

  /// Emoji cờ, vd `🇺🇸`.
  final String flag;

  /// 1 đơn vị = bao nhiêu VND (VND = 1).
  final double rateToVnd;
}

/// Quy đổi qua VND làm trung gian.
double convertCurrency(
        double amount, double fromRateToVnd, double toRateToVnd) =>
    toRateToVnd == 0 ? 0 : amount * fromRateToVnd / toRateToVnd;

/// VND (và tiền không có xu) không lẻ; ngoại tệ khác 2 số lẻ, dấu `,` thập phân.
String formatCurrencyAmount(double v, String code) {
  const noDecimals = {'VND', 'JPY', 'KRW'};
  if (noDecimals.contains(code)) return formatDialogAmount(v);
  final fixed = v.abs().toStringAsFixed(2).split('.');
  final sign = v < 0 ? '-' : '';
  return '$sign${formatDialogAmount(int.parse(fixed[0]))},${fixed[1]}';
}

/// Dialog quy đổi ngoại tệ:
/// - Hai dòng tiền tệ, nút đảo xoay và lật 3D hai dòng.
/// - Tỷ giá live từ [rates] (đổi → nháy xanh ↑ / đỏ ↓), sparkline 7 ngày tự vẽ.
class AppExchangeDialog extends StatefulWidget {
  const AppExchangeDialog({
    super.key,
    required this.currencies,
    this.from = 'USD',
    this.to = 'VND',
    this.initialAmount = 100,
    this.rates,
    this.history = const {},
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  });

  final List<AppCurrency> currencies;
  final String from;
  final String to;
  final double initialAmount;

  /// Cập nhật tỷ giá (code → rateToVnd) theo thời gian thực.
  final Stream<Map<String, double>>? rates;

  /// Lịch sử 7 ngày (code → rateToVnd theo ngày, cũ → mới) cho sparkline.
  final Map<String, List<double>> history;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppExchangeDialog> createState() => _AppExchangeDialogState();
}

class _AppExchangeDialogState extends State<AppExchangeDialog>
    with TickerProviderStateMixin {
  late String _from = widget.from;
  late String _to = widget.to;
  late final Map<String, double> _rates = {
    for (final c in widget.currencies) c.code: c.rateToVnd,
  };
  late final _input = TextEditingController(
    text: _plain(widget.initialAmount),
  );
  StreamSubscription<Map<String, double>>? _sub;

  /// +1 rate went up, -1 down, 0 none — drives the flash colour.
  int _tick = 0;
  int _tickKey = 0;

  late final AnimationController _swap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final AnimationController _spark = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  AppCurrency _cur(String code) =>
      widget.currencies.firstWhere((c) => c.code == code);
  double get _amount => double.tryParse(_input.text.replaceAll(',', '.')) ?? 0;
  double get _pairRate =>
      convertCurrency(1, _rates[_from] ?? 0, _rates[_to] ?? 0);

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  @override
  void initState() {
    super.initState();
    _sub = widget.rates?.listen(_onRates);
  }

  void _onRates(Map<String, double> next) {
    if (!mounted) return;
    final before = _pairRate;
    setState(() => _rates.addAll(next));
    final after = _pairRate;
    if (after != before) {
      setState(() {
        _tick = after > before ? 1 : -1;
        _tickKey++;
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _input.dispose();
    _swap.dispose();
    _spark.dispose();
    super.dispose();
  }

  void _swapCodes() {
    final t = _from;
    _from = _to;
    _to = t;
  }

  Future<void> _doSwap() async {
    DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
    if (MediaQuery.of(context).disableAnimations) {
      setState(_swapCodes);
      return;
    }
    // Flip out → swap at the midpoint → flip back in.
    await _swap.animateTo(0.5, curve: Curves.easeIn);
    if (!mounted) return;
    setState(() {
      _swapCodes();
      _tick = 0;
    });
    _spark.forward(from: 0);
    await _swap.animateTo(1, curve: Curves.easeOut);
    _swap.value = 0;
  }

  Future<void> _pick({required bool from}) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in widget.currencies)
              ListTile(
                leading: Text(c.flag, style: const TextStyle(fontSize: 24)),
                title: Text(c.code,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(c.name),
                trailing: c.code == (from ? _from : _to)
                    ? Icon(Icons.check_rounded, color: widget.accentColor)
                    : null,
                onTap: () => Navigator.of(ctx).pop(c.code),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (from) {
        if (picked == _to) _to = _from;
        _from = picked;
      } else {
        if (picked == _from) _from = _to;
        _to = picked;
      }
      _tick = 0;
    });
    _spark.forward(from: 0);
  }

  List<double>? get _pairHistory {
    final f = widget.history[_from], t = widget.history[_to];
    // VND is the base: its rate is always 1.
    final flat = List<double>.filled(7, 1.0);
    final fh = f ?? (_from == 'VND' ? flat : null);
    final th = t ?? (_to == 'VND' ? flat : null);
    if (fh == null || th == null) return null;
    final n = math.min(fh.length, th.length);
    if (n < 2) return null;
    return [for (var i = 0; i < n; i++) convertCurrency(1, fh[i], th[i])];
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final result =
        convertCurrency(_amount, _rates[_from] ?? 0, _rates[_to] ?? 0);
    final hist = _pairHistory;
    final tickColor = _tick > 0
        ? const Color(0xFF16A34A)
        : _tick < 0
            ? const Color(0xFFDC2626)
            : muted;

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Quy đổi ngoại tệ',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: text),
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _swap,
            builder: (_, __) {
              // 0→0.5 rotates rows away (to 90°), 0.5→1 brings them back.
              final v = _swap.value;
              final angle = (v <= 0.5 ? v : 1 - v) * math.pi;
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Column(
                    children: [
                      _flipRow(
                          angle, _row(from: true, text: text, muted: muted)),
                      const SizedBox(height: 10),
                      _flipRow(
                        -angle,
                        _row(
                            from: false,
                            text: text,
                            muted: muted,
                            value: result),
                      ),
                    ],
                  ),
                  Transform.rotate(
                    angle: v * math.pi,
                    child: Material(
                      color: widget.accentColor,
                      shape: const CircleBorder(),
                      elevation: 4,
                      child: IconButton(
                        onPressed: _doSwap,
                        tooltip: 'Đảo chiều',
                        icon: const Icon(Icons.swap_vert_rounded,
                            color: Colors.white),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TweenAnimationBuilder<double>(
                  // Flash: starts tinted, fades back to muted.
                  key: ValueKey(_tickKey),
                  tween: Tween(begin: 1, end: 0),
                  duration: const Duration(milliseconds: 1200),
                  builder: (_, f, __) => Row(
                    children: [
                      if (_tick != 0)
                        Icon(
                          _tick > 0
                              ? Icons.arrow_drop_up_rounded
                              : Icons.arrow_drop_down_rounded,
                          color: tickColor,
                        ),
                      Flexible(
                        child: Text(
                          '1 $_from = ${formatCurrencyAmount(_pairRate, _to)} $_to',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color:
                                Color.lerp(text, tickColor, _tick == 0 ? 0 : f),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.rates != null)
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF16A34A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('Live', style: TextStyle(fontSize: 11, color: muted)),
                  ],
                ),
            ],
          ),
          if (hist != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 64,
              width: double.infinity,
              child: AnimatedBuilder(
                animation: _spark,
                builder: (_, __) => CustomPaint(
                  painter: _SparklinePainter(
                    values: hist,
                    progress: Curves.easeOutCubic.transform(_spark.value),
                    color: hist.last >= hist.first
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Text('7 ngày qua',
                  style: TextStyle(fontSize: 11, color: muted)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _flipRow(double angle, Widget child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.002)
          ..rotateX(angle),
        child: child,
      );

  Widget _row({
    required bool from,
    required Color text,
    required Color muted,
    double? value,
  }) {
    final c = _cur(from ? _from : _to);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        color: muted.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => _pick(from: from),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Text(c.flag, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.code,
                          style: TextStyle(
                              fontWeight: FontWeight.w800, color: text)),
                      Text(c.name,
                          style: TextStyle(fontSize: 11, color: muted)),
                    ],
                  ),
                  Icon(Icons.expand_more_rounded, size: 18, color: muted),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: from
                ? TextField(
                    controller: _input,
                    textAlign: TextAlign.right,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: text,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  )
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: value ?? 0),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => FittedBox(
                      alignment: Alignment.centerRight,
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatCurrencyAmount(v, c.code),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: widget.accentColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.progress,
    required this.color,
  });

  final List<double> values;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final span = hi - lo == 0 ? 1 : hi - lo;
    Offset at(int i) => Offset(
          i / (values.length - 1) * size.width,
          size.height - 6 - (values[i] - lo) / span * (size.height - 12),
        );
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      final p0 = at(i - 1), p1 = at(i);
      final mid = (p0.dx + p1.dx) / 2;
      line.cubicTo(mid, p0.dy, mid, p1.dy, p1.dx, p1.dy);
    }
    final metric = line.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * progress);

    final fill = Path.from(drawn)
      ..lineTo(
          metric.getTangentForOffset(metric.length * progress)!.position.dx,
          size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    if (progress >= 1) {
      canvas.drawCircle(at(values.length - 1), 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.progress != progress || old.values != values || old.color != color;
}
