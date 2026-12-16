import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';
import 'package:learnflutter/features/cinema_booking/cinema_3d_view.dart';
import 'package:learnflutter/features/cinema_booking/cinema_hall.dart';
import 'package:learnflutter/features/cinema_booking/cinema_painters.dart';

const _showtimes = ['09:30', '12:15', '15:00', '18:45', '21:30'];
const _maxSeats = 8;
const _bookedRatio = 0.3;
const double _seatSize = 24;
const double _seatGap = 4;
const double _aisleGap = 14;

/// Seats already sold for a showtime; seeded so each showtime is stable.
Set<Seat> bookedSeatsFor(int showtime) {
  final random = Random(showtime * 31 + 7);
  return {
    for (final s in hallSeats)
      if (random.nextDouble() < _bookedRatio) s
  };
}

/// Best free seat by view score; ties go to the more central one.
Seat? bestFreeSeat(Set<Seat> taken) {
  Seat? best;
  for (final s in hallSeats) {
    if (taken.contains(s)) continue;
    if (best == null ||
        s.view.score > best.view.score ||
        (s.view.score == best.view.score && s.x.abs() < best.x.abs())) {
      best = s;
    }
  }
  return best;
}

/// Ticket booking: pick seats on the hall map; the last tapped seat gets
/// a live perspective preview of the screen and a viewing-angle report.
class CinemaBookingScreen extends StatefulWidget {
  const CinemaBookingScreen({super.key});

  @override
  State<CinemaBookingScreen> createState() => CinemaBookingScreenState();
}

class CinemaBookingScreenState extends State<CinemaBookingScreen> {
  int _showtime = 3;
  late Set<Seat> _booked = bookedSeatsFor(_showtime);
  final List<Seat> _selected = [];

  /// Seat shown in the 3D view; null = seat map only.
  Seat? _viewing;
  bool _heatmap = false;

  @visibleForTesting
  List<Seat> get selected => _selected;
  @visibleForTesting
  Seat? get viewing => _viewing;

  int get _total => _selected.fold(0, (sum, s) => sum + s.type.price);

  void _changeShowtime(int index) => setState(() {
        _showtime = index;
        _booked = bookedSeatsFor(index);
        _selected.clear();
        _viewing = null;
      });

  void _toggle(Seat seat) {
    if (_booked.contains(seat)) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_selected.remove(seat)) {
        if (_viewing == seat) _viewing = null;
      } else if (_selected.length >= _maxSeats) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(
              content: Text('Tối đa $_maxSeats ghế mỗi lần đặt')));
      } else {
        _selected.add(seat);
        _viewing = seat;
      }
    });
  }

  void _suggest() {
    final seat = bestFreeSeat({..._booked, ..._selected});
    if (seat != null) _toggle(seat);
  }

  void _book() {
    final seats = _selected.map((s) => s.id).join(', ');
    final total = _total;
    setState(() {
      _booked = {..._booked, ..._selected};
      _selected.clear();
      _viewing = null;
    });
    AppDialogEngine.showSuccess(
      context,
      title: 'Đặt vé thành công',
      message:
          'Suất ${_showtimes[_showtime]} · Ghế $seats\nTổng ${formatAmount(total)}₫',
      confirmText: 'Xong',
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final viewing = _viewing;
    return PopScope(
      canPop: viewing == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _viewing = null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(viewing == null
              ? 'Đặt vé xem phim'
              : 'Góc nhìn ghế ${viewing.id}'),
        ),
        body: Stack(children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _movieHeader(),
              const SizedBox(height: 12),
              _showtimePicker(),
              const SizedBox(height: 20),
              _seatMap(scheme),
              const SizedBox(height: 12),
              _legend(scheme),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Bản đồ góc nhìn'),
                    value: _heatmap,
                    onChanged: (v) => setState(() => _heatmap = v),
                  ),
                ),
                TextButton.icon(
                  onPressed: _suggest,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Chọn giúp ghế đẹp'),
                ),
              ]),
            ],
          ),
          // Not an AnimatedSwitcher: a fading-out overlay would still eat taps.
          if (viewing != null)
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(viewing.id),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 300),
                builder: (context, opacity, child) =>
                    Opacity(opacity: opacity, child: child),
                child: _SeatViewOverlay(
                  seat: viewing,
                  booked: _booked,
                  selected: _selected.toSet(),
                  onClose: () => setState(() => _viewing = null),
                ),
              ),
            ),
        ]),
        bottomNavigationBar: _checkoutBar(scheme),
      ),
    );
  }

  Widget _movieHeader() {
    final text = Theme.of(context).textTheme;
    return Row(children: [
      Container(
        width: 56,
        height: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF312E81), Color(0xFFDB2777)],
          ),
        ),
        child: const Icon(Icons.movie_filter, color: Colors.white),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Hành Tinh Cuối Cùng', style: text.titleMedium),
          Text('2D · Phụ đề · 128 phút · T13', style: text.bodySmall),
          Text('Phòng 3 · Màn hình ${Hall.screenWidth.toStringAsFixed(0)}m',
              style: text.bodySmall),
        ]),
      ),
    ]);
  }

  Widget _showtimePicker() => Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < _showtimes.length; i++)
          ChoiceChip(
            label: Text(_showtimes[i]),
            selected: _showtime == i,
            onSelected: (_) => _changeShowtime(i),
          ),
      ]);

  Widget _seatMap(ColorScheme scheme) {
    final rowWidth = Hall.cols * (_seatSize + _seatGap) +
        Hall.aislesAfter.length * _aisleGap;
    return FittedBox(
      child: Column(children: [
        SizedBox(
          width: rowWidth,
          height: 28,
          child: CustomPaint(painter: ScreenArcPainter(scheme.primary)),
        ),
        Text('MÀN HÌNH',
            style: TextStyle(
                letterSpacing: 6,
                fontSize: 11,
                color: scheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        for (var r = 0; r < Hall.rows; r++) _seatRow(r, scheme),
      ]),
    );
  }

  Widget _seatRow(int row, ColorScheme scheme) {
    Widget label() => SizedBox(
          width: 20,
          child: Text(Hall.rowLabel(row),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
        );
    final seats = hallSeats.where((s) => s.row == row);
    return Padding(
      padding: const EdgeInsets.only(bottom: _seatGap),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        label(),
        for (final s in seats) ...[
          _seatTile(s, scheme),
          if (Hall.aislesAfter.contains(s.col + s.span - 1))
            const SizedBox(width: _aisleGap),
        ],
        label(),
      ]),
    );
  }

  Color _typeColor(SeatType type) => switch (type) {
        SeatType.standard => const Color(0xFF64748B),
        SeatType.vip => const Color(0xFFF59E0B),
        SeatType.couple => const Color(0xFFEC4899),
      };

  Color _scoreColor(int score) =>
      Color.lerp(Colors.red, Colors.green, score / 100)!;

  Widget _seatTile(Seat seat, ColorScheme scheme) {
    final booked = _booked.contains(seat);
    final selected = _selected.contains(seat);
    final focused = _viewing == seat;
    final base =
        _heatmap ? _scoreColor(seat.view.score) : _typeColor(seat.type);
    final width = seat.span * _seatSize + (seat.span - 1) * _seatGap;

    return Padding(
      padding: const EdgeInsets.only(right: _seatGap),
      child: Semantics(
        button: true,
        selected: selected,
        enabled: !booked,
        label: 'Ghế ${seat.id}, ${seat.type.label}${booked ? ', đã bán' : ''}',
        child: GestureDetector(
          key: ValueKey('seat-${seat.id}'),
          onTap: () => _toggle(seat),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: width,
            height: _seatSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: booked
                  ? scheme.surfaceContainerHighest
                  : selected
                      ? scheme.primary
                      : base.withValues(alpha: _heatmap ? 0.75 : 0.15),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8), bottom: Radius.circular(4)),
              border: Border.all(
                color: focused
                    ? scheme.onSurface
                    : (booked ? Colors.transparent : base),
                width: focused ? 2 : 1,
              ),
            ),
            child: booked
                ? Icon(Icons.close, size: 12, color: scheme.outline)
                : selected
                    ? Icon(Icons.check, size: 14, color: scheme.onPrimary)
                    : null,
          ),
        ),
      ),
    );
  }

  Widget _legend(ColorScheme scheme) {
    Widget item(Color color, String label, {bool filled = false}) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: filled ? color : color.withValues(alpha: 0.15),
              border: Border.all(color: color),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ]);
    if (_heatmap) {
      return Wrap(spacing: 12, children: [
        item(_scoreColor(100), 'Góc nhìn đẹp', filled: true),
        item(_scoreColor(50), 'Tạm ổn', filled: true),
        item(_scoreColor(0), 'Kém', filled: true),
      ]);
    }
    return Wrap(spacing: 12, runSpacing: 6, children: [
      for (final t in SeatType.values)
        item(_typeColor(t), '${t.label} ${formatAmount(t.price)}₫'),
      item(scheme.primary, 'Đang chọn', filled: true),
      item(scheme.outline, 'Đã bán', filled: true),
    ]);
  }

  Widget? _checkoutBar(ColorScheme scheme) {
    if (_selected.isEmpty) return null;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: scheme.surface,
          boxShadow: const [
            BoxShadow(
                color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))
          ],
        ),
        child: Row(children: [
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_selected.map((s) => s.id).join(', '),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${formatAmount(_total)}₫',
                      style: Theme.of(context).textTheme.titleLarge),
                ]),
          ),
          FilledButton(
              onPressed: _book, child: Text('Đặt ${_selected.length} vé')),
        ]),
      ),
    );
  }
}

/// Full-bleed 3D view of the hall from [seat], with the view report
/// floating on top.
class _SeatViewOverlay extends StatelessWidget {
  const _SeatViewOverlay({
    required this.seat,
    required this.booked,
    required this.selected,
    required this.onClose,
  });

  final Seat seat;
  final Set<Seat> booked;
  final Set<Seat> selected;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final view = seat.view;
    final scoreColor = Color.lerp(Colors.red, Colors.green, view.score / 100)!;
    const label = TextStyle(color: Colors.white70, fontSize: 12);
    const value = TextStyle(
        color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600);

    Widget stat(String name, String v) => Expanded(
          child: Column(
              children: [Text(v, style: value), Text(name, style: label)]),
        );

    return Stack(fit: StackFit.expand, children: [
      Cinema3DView(seat: seat, booked: booked, selected: selected),
      Positioned(
        left: 12,
        right: 12,
        top: 12,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(16),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Ghế ${seat.id} · ${seat.type.label}', style: value),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${view.score} · ${view.verdict}',
                    style: TextStyle(
                        color: scoreColor, fontWeight: FontWeight.w600)),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Về sơ đồ ghế',
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: onClose,
              ),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              stat('Cách màn', '${view.distance.toStringAsFixed(1)} m'),
              stat('Màn chiếm', '${view.fieldOfView.round()}°'),
              stat('Lệch tâm', '${view.horizontalAngle.abs().round()}°'),
              stat('Ngước lên', '${view.verticalAngle.round()}°'),
            ]),
            const SizedBox(height: 8),
            for (final note in view.notes)
              Text('•  $note',
                  style: const TextStyle(color: Colors.white, fontSize: 13)),
          ]),
        ),
      ),
      const Positioned(
        left: 0,
        right: 0,
        bottom: 16,
        child: IgnorePointer(
          child: Text(
            'Kéo để nhìn quanh · chạm đúp để nhìn thẳng',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ),
      ),
    ]);
  }
}
