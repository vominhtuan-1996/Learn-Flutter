import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/recipient_picker_dialog.dart';

class AppSplitShare {
  const AppSplitShare(this.name, this.amount);

  final String name;
  final int amount;

  @override
  String toString() => '$name: $amount';
}

/// Chia đều [total] cho [n] người; phần dư (đồng lẻ) dồn cho người đầu tiên.
List<int> splitEvenly(int total, int n) {
  if (n <= 0) return const [];
  final base = total ~/ n;
  final rest = total - base * n;
  return [for (var i = 0; i < n; i++) base + (i == 0 ? rest : 0)];
}

/// Dialog chia hoá đơn:
/// - Chia đều / tuỳ chỉnh bằng slider (bước 1.000₫), donut chart chạy theo phần chia.
/// - Thanh kiểm tra tổng: đủ → xanh, thiếu → cam "Còn thiếu", dư → đỏ "Vượt".
/// - Nút "Chia đều phần còn lại" cho những người chưa chỉnh.
///
/// Trả về danh sách phần chia (tổng đúng bằng [total]), hoặc `null` khi huỷ.
class AppBillSplitDialog extends StatefulWidget {
  const AppBillSplitDialog({
    super.key,
    required this.total,
    required this.people,
    this.title = 'Chia hoá đơn',
    this.currency = '₫',
    this.confirmText = 'Gửi yêu cầu',
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  }) : assert(people.length >= 2, 'Need at least 2 people to split');

  final int total;
  final List<String> people;
  final String title;
  final String currency;
  final String confirmText;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppBillSplitDialog> createState() => _AppBillSplitDialogState();
}

class _AppBillSplitDialogState extends State<AppBillSplitDialog>
    with SingleTickerProviderStateMixin {
  static const _step = 1000;
  static const _segmentColors = [
    Color(0xFF6366F1),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFF8B5CF6),
    Color(0xFFEF4444),
  ];

  bool _custom = false;
  late List<int> _shares = splitEvenly(widget.total, widget.people.length);

  /// Which people the user touched in custom mode (others absorb the remainder).
  late final List<bool> _touched = List.filled(widget.people.length, false);

  // Donut animation from old shares to new on discrete changes.
  late final AnimationController _donut = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );
  late List<int> _from = _shares;

  int get _sum => _shares.fold(0, (a, b) => a + b);
  int get _diff => widget.total - _sum; // > 0 missing, < 0 over

  @override
  void dispose() {
    _donut.dispose();
    super.dispose();
  }

  void _animateTo(List<int> next) {
    _from = _displayShares;
    setState(() => _shares = next);
    _donut.forward(from: 0);
  }

  List<int> get _displayShares {
    final t = Curves.easeOutCubic.transform(_donut.value);
    return [
      for (var i = 0; i < _shares.length; i++)
        (_from.length == _shares.length
                ? _from[i] + (_shares[i] - _from[i]) * t
                : _shares[i])
            .round(),
    ];
  }

  void _setMode(bool custom) {
    if (custom == _custom) return;
    setState(() => _custom = custom);
    _touched.fillRange(0, _touched.length, false);
    if (!custom) _animateTo(splitEvenly(widget.total, widget.people.length));
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
  }

  void _setShare(int i, double v) {
    final snapped = (v / _step).round() * _step;
    if (snapped == _shares[i]) return;
    setState(() {
      _shares = [..._shares]..[i] = snapped.clamp(0, widget.total);
      _touched[i] = true;
      _from = _shares;
    });
  }

  void _spreadRemainder() {
    final free = [
      for (var i = 0; i < _touched.length; i++)
        if (!_touched[i]) i,
    ];
    final targets =
        free.isEmpty ? List.generate(_shares.length, (i) => i) : free;
    final fixed = [
      for (var i = 0; i < _shares.length; i++)
        if (!targets.contains(i)) _shares[i],
    ].fold(0, (a, b) => a + b);
    final parts =
        splitEvenly(math.max(0, widget.total - fixed), targets.length);
    final next = [..._shares];
    for (var k = 0; k < targets.length; k++) {
      next[targets[k]] = parts[k];
    }
    _animateTo(next);
    DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final diff = _diff;
    final (statusText, statusColor) = diff == 0
        ? ('Đã chia đủ', const Color(0xFF16A34A))
        : diff > 0
            ? (
                'Còn thiếu ${formatDialogAmount(diff)} ${widget.currency}',
                const Color(0xFFF59E0B)
              )
            : (
                'Vượt ${formatDialogAmount(-diff)} ${widget.currency}',
                const Color(0xFFDC2626)
              );

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.title, style: TextStyle(fontSize: 15, color: muted)),
            const SizedBox(height: 12),
            SizedBox.square(
              dimension: 150,
              child: AnimatedBuilder(
                animation: _donut,
                builder: (_, __) => CustomPaint(
                  painter: _DonutPainter(
                    values: _displayShares,
                    total: widget.total,
                    colors: _segmentColors,
                    track: muted.withValues(alpha: 0.15),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Tổng',
                            style: TextStyle(fontSize: 12, color: muted)),
                        FittedBox(
                          child: Text(
                            formatDialogAmount(widget.total),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: text,
                            ),
                          ),
                        ),
                        Text(widget.currency,
                            style: TextStyle(fontSize: 12, color: muted)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Chia đều')),
                ButtonSegment(value: true, label: Text('Tuỳ chỉnh')),
              ],
              selected: {_custom},
              onSelectionChanged: (v) => _setMode(v.first),
              showSelectedIcon: false,
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.people.length,
                itemBuilder: (_, i) => _personRow(i, text, muted),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    diff == 0
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded,
                    size: 18,
                    color: statusColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                  if (_custom && diff != 0)
                    TextButton(
                      onPressed: _spreadRemainder,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Chia đều phần còn lại'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: diff == 0
                  ? () => Navigator.of(context).pop([
                        for (var i = 0; i < widget.people.length; i++)
                          AppSplitShare(widget.people[i], _shares[i]),
                      ])
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: widget.accentColor,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                widget.confirmText,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _personRow(int i, Color text, Color muted) {
    final share = _shares[i];
    final color = _segmentColors[i % _segmentColors.length];
    // Avatar grows with its share of the bill.
    final weight = widget.total == 0 ? 0.0 : share / widget.total;
    final scale = 0.9 + 0.35 * weight.clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 200),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
              ),
              child: RecipientAvatar(name: widget.people[i], size: 34),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.people[i],
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: text,
                        ),
                      ),
                    ),
                    Text(
                      '${formatDialogAmount(share)} ${widget.currency}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  child: _custom
                      ? SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            overlayShape: SliderComponentShape.noOverlay,
                          ),
                          child: Slider(
                            value: share
                                .toDouble()
                                .clamp(0, widget.total.toDouble()),
                            max: widget.total.toDouble(),
                            activeColor: color,
                            inactiveColor: color.withValues(alpha: 0.15),
                            semanticFormatterCallback: (v) =>
                                '${formatDialogAmount(v.round())} ${widget.currency}',
                            onChanged: (v) => _setShare(i, v),
                            onChangeEnd: (_) => DialogFeedback.haptic(
                              DialogHaptic.selection,
                              enabled: widget.haptics,
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.total,
    required this.colors,
    required this.track,
  });

  final List<int> values;
  final int total;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.12;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (total <= 0) return;
    // Over-assigned shares scale down so the ring never exceeds 360°.
    final sum = values.fold<int>(0, (a, b) => a + b);
    final denom = math.max(total, sum).toDouble();
    const gap = 0.04;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / denom * math.pi * 2;
      if (sweep > gap) {
        canvas.drawArc(
          rect,
          start + gap / 2,
          sweep - gap,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.butt
            ..color = colors[i % colors.length],
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.values.toString() != values.toString() || old.track != track;
}
