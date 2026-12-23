import 'package:flutter/material.dart';
import 'package:learnflutter/features/isolate/freeze_tab.dart';
import 'package:learnflutter/features/isolate/transfer_tab.dart';
import 'package:learnflutter/features/isolate/worker_tab.dart';

/// What isolates are for, shown with measurements on this device.
class IsolateScreen extends StatelessWidget {
  const IsolateScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Isolate'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Chống giật'),
                Tab(text: 'Chạy mãi'),
                Tab(text: 'Truyền dữ liệu'),
              ],
            ),
          ),
          body: const SafeArea(
            top: false,
            child: TabBarView(children: [FreezeTab(), WorkerTab(), TransferTab()]),
          ),
        ),
      );
}

/// One way to do the job, and what it cost.
class MeasureTile extends StatelessWidget {
  const MeasureTile({
    super.key,
    required this.title,
    required this.about,
    required this.onRun,
    this.time,
    this.freeze,
  });

  final String title;
  final String about;

  /// Null while something runs.
  final VoidCallback? onRun;
  final Duration? time;
  final Duration? freeze;

  /// Three frames at 60 Hz: from here on people notice.
  static const _visibleFreeze = Duration(milliseconds: 50);

  @override
  Widget build(BuildContext context) {
    final (time, freeze) = (this.time, this.freeze);
    final isFrozen = freeze != null && freeze >= _visibleFreeze;
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(about),
            if (time != null && freeze != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Icon(isFrozen ? Icons.warning_amber : Icons.check_circle_outline, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Mất ${time.inMilliseconds} ms, màn hình đứng ${freeze.inMilliseconds} ms',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        trailing: IconButton(
          tooltip: 'Chạy: $title',
          onPressed: onRun,
          icon: const Icon(Icons.play_arrow),
        ),
      ),
    );
  }
}
