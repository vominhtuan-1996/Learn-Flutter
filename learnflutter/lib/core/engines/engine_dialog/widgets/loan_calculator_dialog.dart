import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

enum AppLoanMethod {
  /// Dư nợ giảm dần — trả góp đều (annuity).
  reducing,

  /// Lãi phẳng — lãi tính trên số tiền vay ban đầu suốt kỳ hạn.
  flat,
}

class AppLoanQuote {
  const AppLoanQuote({
    required this.amount,
    required this.months,
    required this.annualRate,
    required this.method,
    required this.monthlyPayment,
    required this.totalInterest,
  });

  final int amount;
  final int months;
  final double annualRate;
  final AppLoanMethod method;
  final int monthlyPayment;
  final int totalInterest;
}

class AppLoanRow {
  const AppLoanRow(this.month, this.principal, this.interest, this.balance);

  final int month;
  final double principal;
  final double interest;
  final double balance;
}

/// Số tiền trả mỗi tháng.
/// - [AppLoanMethod.reducing]: `P·r / (1 − (1+r)^−n)`, r = lãi năm / 12.
/// - [AppLoanMethod.flat]: `P/n + P·lãi năm/12`.
double loanMonthlyPayment(
  num amount,
  int months,
  double annualRatePct, {
  AppLoanMethod method = AppLoanMethod.reducing,
}) {
  if (months <= 0) return 0;
  final r = annualRatePct / 100 / 12;
  if (method == AppLoanMethod.flat) return amount / months + amount * r;
  if (r == 0) return amount / months;
  return amount * r / (1 - math.pow(1 + r, -months));
}

/// Lịch trả nợ theo tháng (gốc, lãi, dư nợ còn lại).
List<AppLoanRow> loanSchedule(
  num amount,
  int months,
  double annualRatePct, {
  AppLoanMethod method = AppLoanMethod.reducing,
}) {
  final r = annualRatePct / 100 / 12;
  final pay = loanMonthlyPayment(amount, months, annualRatePct, method: method);
  var balance = amount.toDouble();
  return [
    for (var m = 1; m <= months; m++)
      () {
        final interest =
            method == AppLoanMethod.flat ? amount * r : balance * r;
        final principal =
            method == AppLoanMethod.flat ? amount / months : pay - interest;
        balance = math.max(0, balance - principal);
        return AppLoanRow(m, principal, interest.toDouble(), balance);
      }(),
  ];
}

/// Dialog tính khoản vay / trả góp:
/// - Slider số tiền & lãi suất, chip kỳ hạn, chuyển Dư nợ giảm dần / Lãi phẳng.
/// - Số tiền trả hàng tháng đếm mượt, donut gốc vs lãi, mở rộng lịch trả nợ.
///
/// Trả về [AppLoanQuote] khi bấm "Đăng ký vay", hoặc `null` khi đóng.
class AppLoanCalculatorDialog extends StatefulWidget {
  const AppLoanCalculatorDialog({
    super.key,
    this.minAmount = 5000000,
    this.maxAmount = 500000000,
    this.initialAmount = 50000000,
    this.terms = const [6, 12, 18, 24, 36, 48, 60],
    this.initialTerm = 12,
    this.initialRate = 12,
    this.minRate = 6,
    this.maxRate = 24,
    this.currency = '₫',
    this.confirmText = 'Đăng ký vay',
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  });

  final int minAmount;
  final int maxAmount;
  final int initialAmount;
  final List<int> terms;
  final int initialTerm;

  /// Lãi suất năm (%).
  final double initialRate;
  final double minRate;
  final double maxRate;
  final String currency;
  final String confirmText;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppLoanCalculatorDialog> createState() =>
      _AppLoanCalculatorDialogState();
}

class _AppLoanCalculatorDialogState extends State<AppLoanCalculatorDialog> {
  static const _amountStep = 1000000;
  static const _interestColor = Color(0xFFF59E0B);

  late int _amount = widget.initialAmount;
  late int _months = widget.initialTerm;
  late double _rate = widget.initialRate;
  AppLoanMethod _method = AppLoanMethod.reducing;
  bool _showSchedule = false;

  double get _monthly =>
      loanMonthlyPayment(_amount, _months, _rate, method: _method);
  double get _totalInterest => _monthly * _months - _amount;

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final accent = widget.accentColor;
    final interest = math.max(0.0, _totalInterest);
    final total = _amount + interest;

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
              Text('Trả hàng tháng',
                  style: TextStyle(fontSize: 14, color: muted)),
              TweenAnimationBuilder<double>(
                tween: Tween(end: _monthly),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${formatDialogAmount(v)} ${widget.currency}',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox.square(
                    dimension: 96,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: total == 0 ? 0 : interest / total),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      builder: (_, share, __) => CustomPaint(
                        painter: _SplitDonutPainter(
                          share: share,
                          principalColor: accent,
                          interestColor: _interestColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        _legend('Gốc', _amount.toDouble(), accent, text, muted),
                        _legend(
                            'Tổng lãi', interest, _interestColor, text, muted),
                        const Divider(height: 14),
                        _legend('Tổng phải trả', total, null, text, muted,
                            bold: true),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<AppLoanMethod>(
                segments: const [
                  ButtonSegment(
                      value: AppLoanMethod.reducing,
                      label: Text('Dư nợ giảm dần')),
                  ButtonSegment(
                      value: AppLoanMethod.flat, label: Text('Lãi phẳng')),
                ],
                selected: {_method},
                onSelectionChanged: (v) {
                  setState(() => _method = v.first);
                  DialogFeedback.haptic(DialogHaptic.selection,
                      enabled: widget.haptics);
                },
                showSelectedIcon: false,
              ),
              const SizedBox(height: 12),
              _sliderBlock(
                label: 'Số tiền vay',
                value: '${formatDialogAmount(_amount)} ${widget.currency}',
                child: Slider(
                  value: _amount.toDouble(),
                  min: widget.minAmount.toDouble(),
                  max: widget.maxAmount.toDouble(),
                  divisions:
                      (widget.maxAmount - widget.minAmount) ~/ _amountStep,
                  activeColor: accent,
                  semanticFormatterCallback: (v) =>
                      '${formatDialogAmount(v.round())} ${widget.currency}',
                  onChanged: (v) => setState(() => _amount = v.round()),
                  onChangeEnd: (_) => DialogFeedback.haptic(
                      DialogHaptic.selection,
                      enabled: widget.haptics),
                ),
                text: text,
                muted: muted,
              ),
              _sliderBlock(
                label: 'Lãi suất năm',
                value: '${_rate.toStringAsFixed(1)}%',
                child: Slider(
                  value: _rate,
                  min: widget.minRate,
                  max: widget.maxRate,
                  divisions: ((widget.maxRate - widget.minRate) * 10).round(),
                  activeColor: _interestColor,
                  onChanged: (v) =>
                      setState(() => _rate = (v * 10).round() / 10),
                  onChangeEnd: (_) => DialogFeedback.haptic(
                      DialogHaptic.selection,
                      enabled: widget.haptics),
                ),
                text: text,
                muted: muted,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Kỳ hạn',
                    style: TextStyle(fontSize: 13, color: muted)),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in widget.terms)
                    ChoiceChip(
                      label: Text('$m tháng'),
                      selected: _months == m,
                      onSelected: (_) {
                        setState(() => _months = m);
                        DialogFeedback.haptic(DialogHaptic.selection,
                            enabled: widget.haptics);
                      },
                      showCheckmark: false,
                      selectedColor: accent.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _months == m ? accent : text,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => setState(() => _showSchedule = !_showSchedule),
                icon: AnimatedRotation(
                  turns: _showSchedule ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(Icons.expand_more_rounded),
                ),
                label:
                    Text(_showSchedule ? 'Ẩn lịch trả nợ' : 'Xem lịch trả nợ'),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: _showSchedule
                    ? _schedule(text, muted)
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(AppLoanQuote(
                  amount: _amount,
                  months: _months,
                  annualRate: _rate,
                  method: _method,
                  monthlyPayment: _monthly.round(),
                  totalInterest: interest.round(),
                )),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(widget.confirmText,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 6),
              Text(
                'Số liệu mang tính tham khảo, khoản vay thực tế phụ thuộc kết quả thẩm định.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legend(String label, double v, Color? dot, Color text, Color muted,
          {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            if (dot != null) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: 13, color: bold ? text : muted)),
            ),
            Text(
              formatDialogAmount(v),
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );

  Widget _sliderBlock({
    required String label,
    required String value,
    required Widget child,
    required Color text,
    required Color muted,
  }) =>
      Column(
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(label,
                      style: TextStyle(fontSize: 13, color: muted))),
              Text(value,
                  style: TextStyle(fontWeight: FontWeight.w700, color: text)),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              overlayShape: SliderComponentShape.noOverlay,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: child,
            ),
          ),
        ],
      );

  Widget _schedule(Color text, Color muted) {
    final rows = loanSchedule(_amount, _months, _rate, method: _method);
    const shown = 12;
    TextStyle cell({bool head = false}) => TextStyle(
          fontSize: 11.5,
          fontWeight: head ? FontWeight.w700 : FontWeight.w500,
          color: head ? muted : text,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    Widget row(List<String> cols, {bool head = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                  width: 34, child: Text(cols[0], style: cell(head: head))),
              for (final c in cols.skip(1))
                Expanded(
                  child: Text(c,
                      textAlign: TextAlign.right, style: cell(head: head)),
                ),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: muted.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          row(['Kỳ', 'Gốc', 'Lãi', 'Còn lại'], head: true),
          for (final r in rows.take(shown))
            row([
              '${r.month}',
              formatDialogAmount(r.principal),
              formatDialogAmount(r.interest),
              formatDialogAmount(r.balance),
            ]),
          if (rows.length > shown)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('… và ${rows.length - shown} kỳ nữa',
                  style: TextStyle(fontSize: 11, color: muted)),
            ),
        ],
      ),
    );
  }
}

class _SplitDonutPainter extends CustomPainter {
  _SplitDonutPainter({
    required this.share,
    required this.principalColor,
    required this.interestColor,
  });

  /// Interest share of the total (0..1).
  final double share;
  final Color principalColor, interestColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.16;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final interestSweep = math.pi * 2 * share;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 - interestSweep, false,
        p..color = principalColor);
    canvas.drawArc(rect, -math.pi / 2 + math.pi * 2 - interestSweep,
        interestSweep, false, p..color = interestColor);
  }

  @override
  bool shouldRepaint(_SplitDonutPainter old) => old.share != share;
}
