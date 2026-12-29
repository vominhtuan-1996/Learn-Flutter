import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:learnflutter/features/isolate/freeze_meter.dart';
import 'package:learnflutter/features/isolate/heavy_work.dart';
import 'package:learnflutter/features/isolate/isolate_screen.dart';

/// Isolates share no memory, so data has to travel. What that costs depends on the way.
class TransferTab extends StatefulWidget {
  const TransferTab({super.key, this.rows = 200000, this.megabytes = 50});

  final int rows;
  final int megabytes;

  @override
  State<TransferTab> createState() => _TransferTabState();
}

/// Gets things ready, off the clock, and returns the part to measure.
typedef _Way = Future<Future<int> Function()> Function(DataSink sink);

class _TransferTabState extends State<TransferTab>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final _ways = <(String, String, _Way)>[
    (
      'Gửi ${widget.rows} Map',
      'send() chép từng đối tượng, ngay trên luồng UI.',
      (sink) async {
        final rows = await makeRowsInIsolate(widget.rows);
        return () => sink.send(rows);
      },
    ),
    (
      'Nhận ${widget.rows} Map',
      'Isolate.run trả kết quả mà không chép. Tạo dữ liệu trong isolate rồi nhận về.',
      (_) async => () async => (await makeRowsInIsolate(widget.rows)).length,
    ),
    (
      'Gửi ${widget.megabytes} MB Uint8List',
      'Vẫn chép, nhưng là một khối liền nên nhanh.',
      (sink) async {
        final bytes = Uint8List(widget.megabytes << 20);
        return () => sink.send(bytes);
      },
    ),
    (
      'Gửi ${widget.megabytes} MB TransferableTypedData',
      'Gói sẵn một lần, lúc gửi chỉ chuyển quyền sở hữu.',
      (sink) async {
        final bytes = TransferableTypedData.fromList([Uint8List(widget.megabytes << 20)]);
        return () => sink.send(bytes);
      },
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
    final sink = await DataSink.start();
    try {
      final send = await _ways[index].$3(sink);
      if (!mounted) return;
      final result = await _meter.watch(send);
      if (mounted) setState(() => _results[index] = result);
    } finally {
      sink.close();
      if (mounted) setState(() => _running = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const LinearProgressIndicator(),
        const SizedBox(height: 16),
        const Text('Isolate không dùng chung bộ nhớ: dữ liệu phải được chép hoặc chuyển giao.'),
        const SizedBox(height: 8),
        for (final (i, (title, about, _)) in _ways.indexed)
          MeasureTile(
            title: title,
            about: _running == i ? 'Đang chạy…' : about,
            onRun: _running == null ? () => _run(i) : null,
            time: _results[i]?.time,
            freeze: _results[i]?.freeze,
          ),
      ],
    );
  }
}
