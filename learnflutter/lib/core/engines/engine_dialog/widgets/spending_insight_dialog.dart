import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

class AppSpendingCategory {
  const AppSpendingCategory({
    required this.name,
    required this.amount,
    required this.icon,
    required this.color,
    this.previous,
  });

  final String name;
  final int amount;
  final IconData icon;
  final Color color;

  /// Chi tiêu tháng trước — null → không so sánh.
  final int? previous;
}

/// % thay đổi so với kỳ trước (null nếu không có kỳ trước hoặc kỳ trước = 0).
double? spendingChange(int current, int? previous) {
  if (previous == null || previous == 0) return null;
  return (current - previous) / previous * 100;
}

/// Dialog tổng kết chi tiêu tháng:
/// - Tổng chi + chip so với tháng trước (tăng → đỏ ↑, giảm → xanh ↓).
/// - Chuyển Donut / Cột; biểu đồ chạy vào lần lượt.
/// - Chạm một danh mục → mở rộng so sánh với tháng trước, lát donut tương ứng bật ra.
class AppSpendingInsightDialog extends StatefulWidget {
  const AppSpendingInsightDialog({
    super.key,
    required this.categories,
    this.periodLabel = 'Tháng này',
    this.currency = '₫',
    this.haptics = true,
  });

  final List<AppSpendingCategory> categories;
  final String periodLabel;
  final String currency;
  final bool haptics;

  @override
  State<AppSpendingInsightDialog> createState() =>
      _AppSpendingInsightDialogState();
}

class _AppSpendingInsightDialogState extends State<AppSpendingInsightDialog>
    with SingleTickerProviderStateMixin {
  bool _bars = false;
  int? _selected;
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  late final List<AppSpendingCategory> _sorted = [...widget.categories]
    ..sort((a, b) => b.amount.compareTo(a.amount));

  int get _total => _sorted.fold(0, (a, c) => a + c.amount);
  int? get _prevTotal => _sorted.every((c) => c.previous != null)
      ? _sorted.fold<int>(0, (a, c) => a + c.previous!)
      : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _intro.value = 1;
    } else if (_intro.isDismissed) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  void _toggle(int i) {
    setState(() => _selected = _selected == i ? null : i);
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final change = spendingChange(_total, _prevTotal);

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Chi tiêu • ${widget.periodLabel}',
                style: TextStyle(fontSize: 14, color: muted)),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: _total.toDouble()),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${formatDialogAmount(v)} ${widget.currency}',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                if (change != null) ...[
                  const SizedBox(width: 10),
                  _changeChip(change, small: false),
                ],
              ],
            ),
            if (change != null)
              Text('so với kỳ trước',
                  style: TextStyle(fontSize: 12, color: muted)),
            const SizedBox(height: 14),
            Center(
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.donut_large_rounded, size: 18),
                    label: Text('Donut'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.bar_chart_rounded, size: 18),
                    label: Text('Cột'),
                  ),
                ],
                selected: {_bars},
                onSelectionChanged: (v) {
                  setState(() => _bars = v.first);
                  if (!MediaQuery.of(context).disableAnimations) {
                    _intro.forward(from: 0);
                  }
                },
                showSelectedIcon: false,
              ),
            ),
            const SizedBox(height: 12),
            AnimatedBuilder(
              animation: _intro,
              builder: (_, __) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _bars ? _barChart(muted) : _donut(muted),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _sorted.length,
                itemBuilder: (_, i) => _categoryRow(i, text, muted)
                    .animate(delay: (50 * i).ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _donut(Color muted) => Center(
        key: const ValueKey('donut'),
        child: SizedBox.square(
          dimension: 170,
          child: CustomPaint(
            painter: _SpendDonutPainter(
              values: [for (final c in _sorted) c.amount],
              colors: [for (final c in _sorted) c.color],
              progress: Curves.easeOutCubic.transform(_intro.value),
              selected: _selected,
              track: muted.withValues(alpha: 0.12),
            ),
            child: Center(
              child: _selected == null
                  ? Icon(Icons.pie_chart_outline_rounded,
                      color: muted.withValues(alpha: 0.5), size: 32)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_sorted[_selected!].icon,
                            color: _sorted[_selected!].color),
                        Text(
                          '${(_sorted[_selected!].amount / math.max(1, _total) * 100).round()}%',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: _sorted[_selected!].color,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );

  Widget _barChart(Color muted) {
    final maxV = _sorted.fold<int>(1, (m, c) => math.max(m, c.amount));
    return SizedBox(
      key: const ValueKey('bars'),
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _sorted.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => _toggle(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Staggered grow: each bar starts a little later.
                      Container(
                        height: 120 *
                            (_sorted[i].amount / maxV) *
                            Curves.easeOutBack
                                .transform(
                                  ((_intro.value - i * 0.08) / (1 - i * 0.08))
                                      .clamp(0.0, 1.0),
                                )
                                .clamp(0.0, 1.2),
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color.lerp(_sorted[i].color, Colors.white, 0.2)!,
                              _sorted[i].color,
                            ],
                          ),
                          boxShadow: _selected == i
                              ? [
                                  BoxShadow(
                                    color:
                                        _sorted[i].color.withValues(alpha: 0.5),
                                    blurRadius: 12,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Icon(_sorted[i].icon, size: 16, color: _sorted[i].color),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _categoryRow(int i, Color text, Color muted) {
    final c = _sorted[i];
    final open = _selected == i;
    final change = spendingChange(c.amount, c.previous);
    final share = c.amount / math.max(1, _total);

    return InkWell(
      onTap: () => _toggle(i),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: open ? c.color.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: c.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(c.icon, size: 18, color: c.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name,
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: text)),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: share,
                          minHeight: 5,
                          color: c.color,
                          backgroundColor: c.color.withValues(alpha: 0.12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatDialogAmount(c.amount),
                      style:
                          TextStyle(fontWeight: FontWeight.w700, color: text),
                    ),
                    if (change != null) _changeChip(change, small: true),
                  ],
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              child: open && c.previous != null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10, left: 46),
                      child: Column(
                        children: [
                          _compareBar('Kỳ này', c.amount, c, muted, text),
                          const SizedBox(height: 6),
                          _compareBar('Kỳ trước', c.previous!, c, muted, text,
                              faded: true),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _compareBar(
      String label, int v, AppSpendingCategory c, Color muted, Color text,
      {bool faded = false}) {
    final maxV = math.max(1, math.max(c.amount, c.previous ?? 0));
    return Row(
      children: [
        SizedBox(
          width: 64,
          child: Text(label, style: TextStyle(fontSize: 11, color: muted)),
        ),
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: v / maxV),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (_, f, __) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: f,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: faded ? c.color.withValues(alpha: 0.35) : c.color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(formatDialogAmount(v),
            style: TextStyle(fontSize: 11, color: text)),
      ],
    );
  }

  /// Spending up is bad (red ↑), down is good (green ↓).
  Widget _changeChip(double pct, {required bool small}) {
    final up = pct > 0;
    final color = pct == 0
        ? const Color(0xFF64748B)
        : up
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 4 : 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            pct == 0
                ? Icons.remove_rounded
                : up
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
            size: small ? 11 : 14,
            color: color,
          ),
          Text(
            '${pct.abs().toStringAsFixed(pct.abs() < 10 ? 1 : 0)}%',
            style: TextStyle(
              fontSize: small ? 10.5 : 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendDonutPainter extends CustomPainter {
  _SpendDonutPainter({
    required this.values,
    required this.colors,
    required this.progress,
    required this.selected,
    required this.track,
  });

  final List<int> values;
  final List<Color> colors;
  final double progress;
  final int? selected;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.14;
    final c = size.center(Offset.zero);
    final r = size.width / 2 - stroke / 2 - 6;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    const gap = 0.03;
    var start = -math.pi / 2;
    final reveal = math.pi * 2 * progress;
    for (var i = 0; i < values.length; i++) {
      final full = values[i] / total * math.pi * 2;
      // Sweep in clockwise as `progress` grows.
      final visible = (reveal - (start + math.pi / 2)).clamp(0.0, full);
      if (visible > gap) {
        final mid = start + full / 2;
        // Selected slice pops outward and thickens.
        final pop = i == selected
            ? Offset(math.cos(mid), math.sin(mid)) * 6
            : Offset.zero;
        canvas.drawArc(
          Rect.fromCircle(center: c + pop, radius: r),
          start + gap / 2,
          visible - gap,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = i == selected ? stroke + 6 : stroke
            ..color = colors[i],
        );
      }
      start += full;
    }
  }

  @override
  bool shouldRepaint(_SpendDonutPainter old) =>
      old.progress != progress || old.selected != selected;
}
