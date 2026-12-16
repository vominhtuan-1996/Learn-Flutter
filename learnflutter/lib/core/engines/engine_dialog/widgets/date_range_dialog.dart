import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

/// Preset khoảng ngày — [build] nhận "hôm nay" để dễ test.
class AppDateRangePreset {
  const AppDateRangePreset(this.label, this.build);

  final String label;
  final DateTimeRange Function(DateTime today) build;

  static final last7Days = AppDateRangePreset(
    '7 ngày',
    (t) => DateTimeRange(
        start: _day(t).subtract(const Duration(days: 6)), end: _day(t)),
  );
  static final last30Days = AppDateRangePreset(
    '30 ngày',
    (t) => DateTimeRange(
        start: _day(t).subtract(const Duration(days: 29)), end: _day(t)),
  );
  static final thisMonth = AppDateRangePreset(
    'Tháng này',
    (t) => DateTimeRange(start: DateTime(t.year, t.month), end: _day(t)),
  );
  static final lastMonth = AppDateRangePreset(
    'Tháng trước',
    (t) => DateTimeRange(
      start: DateTime(t.year, t.month - 1),
      end: DateTime(t.year, t.month, 0), // day 0 = last day of previous month
    ),
  );

  static List<AppDateRangePreset> get defaults =>
      [last7Days, last30Days, thisMonth, lastMonth];
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// `dd/MM/yyyy`.
String formatDialogDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Dialog chọn khoảng ngày:
/// - Lịch tuần bắt đầu Thứ 2, đổi tháng trượt ngang theo hướng.
/// - Chạm ngày đầu rồi ngày cuối (chạm ngày trước ngày đầu → đảo); dải highlight liền mạch.
/// - Preset nhanh, đánh dấu hôm nay, ngày ngoài [firstDate]–[lastDate] bị khoá.
///
/// Trả về `DateTimeRange`, hoặc `null` khi huỷ.
class AppDateRangeDialog extends StatefulWidget {
  AppDateRangeDialog({
    super.key,
    this.initialRange,
    DateTime? firstDate,
    DateTime? lastDate,
    DateTime? today,
    List<AppDateRangePreset>? presets,
    this.title = 'Chọn khoảng thời gian',
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  })  : today = _day(today ?? DateTime.now()),
        firstDate = _day(firstDate ?? DateTime(2000)),
        lastDate = _day(lastDate ?? today ?? DateTime.now()),
        presets = presets ?? AppDateRangePreset.defaults;

  final DateTimeRange? initialRange;
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime today;
  final List<AppDateRangePreset> presets;
  final String title;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppDateRangeDialog> createState() => _AppDateRangeDialogState();
}

class _AppDateRangeDialogState extends State<AppDateRangeDialog> {
  static const _weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  late DateTime? _start =
      widget.initialRange == null ? null : _day(widget.initialRange!.start);
  late DateTime? _end =
      widget.initialRange == null ? null : _day(widget.initialRange!.end);
  late DateTime _month =
      DateTime((_end ?? widget.today).year, (_end ?? widget.today).month);
  int _direction = 1; // slide direction for month changes

  bool _enabled(DateTime d) =>
      !d.isBefore(widget.firstDate) && !d.isAfter(widget.lastDate);

  void _tap(DateTime d) {
    if (!_enabled(d)) return;
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    setState(() {
      if (_start == null || _end != null) {
        _start = d;
        _end = null;
      } else if (d.isBefore(_start!)) {
        _end = _start;
        _start = d;
      } else {
        _end = d;
      }
    });
  }

  void _applyPreset(AppDateRangePreset p) {
    final r = p.build(widget.today);
    final start =
        r.start.isBefore(widget.firstDate) ? widget.firstDate : r.start;
    final end = r.end.isAfter(widget.lastDate) ? widget.lastDate : r.end;
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    setState(() {
      _start = start;
      _end = end;
      final target = DateTime(end.year, end.month);
      _direction = target.isBefore(_month) ? -1 : 1;
      _month = target;
    });
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    final firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    if (next.isBefore(firstMonth) || next.isAfter(lastMonth)) return;
    setState(() {
      _direction = delta;
      _month = next;
    });
  }

  bool _isPresetActive(AppDateRangePreset p) {
    if (_start == null || _end == null) return false;
    final r = p.build(widget.today);
    return _day(r.start) == _start && _day(r.end) == _end;
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final days = _end == null || _start == null
        ? null
        : _end!.difference(_start!).inDays + 1;

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: text),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final p in widget.presets)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(p.label),
                      selected: _isPresetActive(p),
                      onSelected: (_) => _applyPreset(p),
                      showCheckmark: false,
                      selectedColor: widget.accentColor.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _isPresetActive(p) ? widget.accentColor : text,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              IconButton(
                onPressed: () => _shiftMonth(-1),
                tooltip: 'Tháng trước',
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    'Tháng ${_month.month}, ${_month.year}',
                    key: ValueKey(_month),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700, color: text),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _shiftMonth(1),
                tooltip: 'Tháng sau',
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Row(
            children: [
              for (final w in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: w == 'CN' ? const Color(0xFFDC2626) : muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRect(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, a) {
                final incoming = child.key == ValueKey(_month);
                final dx = (incoming ? 1.0 : -1.0) * _direction;
                return SlideTransition(
                  position: Tween(begin: Offset(dx, 0), end: Offset.zero)
                      .animate(CurvedAnimation(
                          parent: a, curve: Curves.easeOutCubic)),
                  child: child,
                );
              },
              child: KeyedSubtree(
                key: ValueKey(_month),
                child: _grid(text, muted),
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              _start == null
                  ? 'Chọn ngày bắt đầu'
                  : _end == null
                      ? '${formatDialogDate(_start!)} → chọn ngày kết thúc'
                      : '${formatDialogDate(_start!)} – ${formatDialogDate(_end!)} • $days ngày',
              key: ValueKey('$_start$_end'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _end == null ? muted : text,
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _start != null && _end != null
                ? () => Navigator.of(context)
                    .pop(DateTimeRange(start: _start!, end: _end!))
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: widget.accentColor,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Áp dụng',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _grid(Color text, Color muted) {
    final first = DateTime(_month.year, _month.month);
    final lead = first.weekday - 1; // Monday-first
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = lead + daysInMonth;
    final rows = (cells / 7).ceil();

    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                    child: _cell(
                        r * 7 + c - lead + 1, daysInMonth, c, text, muted)),
            ],
          ),
      ],
    );
  }

  Widget _cell(int day, int daysInMonth, int col, Color text, Color muted) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 44);
    final d = DateTime(_month.year, _month.month, day);
    final enabled = _enabled(d);
    final isStart = d == _start;
    final isEnd = d == _end;
    final inRange = _start != null &&
        _end != null &&
        !d.isBefore(_start!) &&
        !d.isAfter(_end!);
    final endpoint = isStart || isEnd;
    final isToday = d == widget.today;
    final accent = widget.accentColor;

    // Band: continuous fill between start and end, capped at row edges and endpoints.
    final roundLeft = isStart || col == 0 || day == 1;
    final roundRight = isEnd || col == 6 || day == daysInMonth;
    final band = inRange && _start != _end
        ? BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(roundLeft ? 22 : 0),
              right: Radius.circular(roundRight ? 22 : 0),
            ),
          )
        : null;

    return Semantics(
      button: enabled,
      selected: inRange,
      label: formatDialogDate(d),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? () => _tap(d) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 44,
          margin: const EdgeInsets.symmetric(vertical: 2),
          decoration: band,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              width: endpoint ? 40 : 36,
              height: endpoint ? 40 : 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: endpoint ? accent : Colors.transparent,
                boxShadow: endpoint
                    ? [
                        BoxShadow(
                            color: accent.withValues(alpha: 0.35),
                            blurRadius: 8)
                      ]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    '$day',
                    style: TextStyle(
                      fontWeight: endpoint || isToday
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: !enabled
                          ? muted.withValues(alpha: 0.35)
                          : endpoint
                              ? Colors.white
                              : col == 6
                                  ? const Color(0xFFDC2626)
                                  : text,
                    ),
                  ),
                  if (isToday)
                    Positioned(
                      bottom: 5,
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: endpoint ? Colors.white : accent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
