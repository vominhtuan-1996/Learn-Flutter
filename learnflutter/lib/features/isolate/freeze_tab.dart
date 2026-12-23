import 'package:flutter/material.dart';
import 'package:learnflutter/features/isolate/freeze_meter.dart';
import 'package:learnflutter/features/isolate/heavy_work.dart';
import 'package:learnflutter/features/isolate/isolate_screen.dart';

/// The same heavy job on the UI isolate, on another one and on four.
class FreezeTab extends StatefulWidget {
  const FreezeTab({super.key, this.limit = 3000000});

  final int limit;

  @override
  State<FreezeTab> createState() => _FreezeTabState();
}

class _FreezeTabState extends State<FreezeTab>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final _ways = <(String, String, Future<int> Function())>[
    (
      'Trên luồng UI',
      'Vòng quay đứng lại, chạm không ăn.',
      () async => countPrimes(0, widget.limit),
    ),
    (
      'Trong 1 isolate',
      'Lâu như trên, nhưng màn hình vẫn mượt.',
      () => countPrimesInIsolates(widget.limit, isolates: 1),
    ),
    (
      'Chia cho 4 isolate',
      'Chạy song song trên nhiều nhân nên nhanh hơn.',
      () => countPrimesInIsolates(widget.limit, isolates: 4),
    ),
  ];
  late final FreezeMeter _meter;
  final _results = <int, ({int result, Duration time, Duration freeze})>{};
  int? _running;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _meter = FreezeMeter(this);
  }

  @override
  void dispose() {
    _meter.dispose();
    super.dispose();
  }

  Future<void> _run(int index) async {
    setState(() => _running = index);
    final result = await _meter.watch(_ways[index].$3);
    if (!mounted) return;
    setState(() {
      _running = null;
      _results[index] = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Center(
          child: SizedBox.square(dimension: 72, child: CircularProgressIndicator(strokeWidth: 8)),
        ),
        const SizedBox(height: 16),
        Text(
          'Đếm số nguyên tố nhỏ hơn ${widget.limit}. Nhìn vòng quay khi chạy từng cách.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        for (final (i, (title, about, _)) in _ways.indexed)
          MeasureTile(
            title: title,
            about: _running == i ? 'Đang chạy…' : about,
            onRun: _running == null ? () => _run(i) : null,
            time: _results[i]?.time,
            freeze: _results[i]?.freeze,
          ),
        if (_results.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Kết quả: ${_results.values.last.result} số nguyên tố',
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
