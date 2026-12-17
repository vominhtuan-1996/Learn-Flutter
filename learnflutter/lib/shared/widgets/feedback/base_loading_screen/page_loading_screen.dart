import 'package:flutter/material.dart';
import 'package:learnflutter/core/global/func_global.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/base_loading.dart';

/// Shows how [BaseLoading] covers the screen while work is running.
class PageLoadingScreen extends StatefulWidget {
  const PageLoadingScreen({super.key, this.message = 'Đang tải...'});

  final String message;

  @override
  State<PageLoadingScreen> createState() => _PageLoadingScreenState();
}

class _PageLoadingScreenState extends State<PageLoadingScreen> {
  String _result = 'Chọn một tình huống để chạy';

  /// Null before the first run.
  bool? _isSuccess;

  void _report(String result, {required bool isSuccess}) {
    if (!mounted) return;
    setState(() {
      _result = result;
      _isSuccess = isSuccess;
    });
  }

  void _load(Duration duration, {String? message, bool fails = false}) =>
      getLoadingCubit(context).showLoading(
        message: message ?? widget.message,
        func: () async {
          await Future<void>.delayed(duration);
          if (fails) throw 'Mất kết nối';
        },
        onSuccess: (_) => _report('Xong sau ${duration.inSeconds} giây', isSuccess: true),
        onFailed: (error) => _report('Lỗi: $error', isSuccess: false),
      );

  @override
  Widget build(BuildContext context) => BaseLoading(
        appBar: AppBar(title: const Text('Page Loading')),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: switch (_isSuccess) {
                  null => const Icon(Icons.touch_app_rounded),
                  true => const Icon(Icons.check_circle_rounded, color: Colors.green),
                  false => Icon(Icons.error_rounded, color: Theme.of(context).colorScheme.error),
                },
                title: Text(_result),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => _load(const Duration(seconds: 2)),
              child: const Text('Tải 2 giây'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () => _load(const Duration(seconds: 1), fails: true),
              child: const Text('Tải bị lỗi'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () {
                _load(const Duration(seconds: 4));
                _load(const Duration(seconds: 1), message: 'Hai việc chạy cùng lúc...');
              },
              child: const Text('Hai việc cùng lúc: 1 và 4 giây'),
            ),
          ],
        ),
      );
}
