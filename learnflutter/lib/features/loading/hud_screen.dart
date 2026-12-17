import 'dart:async';

import 'package:bmprogresshud/bmprogresshud.dart';
import 'package:flutter/material.dart';
import 'package:flutter_progress_hud/flutter_progress_hud.dart';
import 'package:learnflutter/shared/widgets/feedback/mt_progress_hub.dart';

/// The HUD of the app, and the two packages it can be compared with.
class HudScreen extends StatefulWidget {
  const HudScreen({super.key});

  @override
  State<HudScreen> createState() => _HudScreenState();
}

class _HudScreenState extends State<HudScreen> {
  /// Hides or advances the HUD that is showing.
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    MTProgressHub.hide();
    super.dispose();
  }

  /// Busy for two seconds, and then the result in the same card.
  void _run({required bool succeeds}) {
    MTProgressHub.show(context, message: 'Đang gửi...');
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () {
      succeeds
          ? MTProgressHub.success(context, message: 'Đã gửi')
          : MTProgressHub.error(context, message: 'Mất kết nối, thử lại sau');
    });
  }

  void _upload() {
    MTProgressHub.show(context, message: 'Đang tải ảnh lên', progress: 0);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 25), (timer) {
      if (timer.tick < 100) {
        MTProgressHub.show(context, message: 'Đang tải ảnh lên', progress: timer.tick / 100);
      } else {
        timer.cancel();
        MTProgressHub.success(context, message: 'Đã tải lên');
      }
    });
  }

  void _showSimple(BuildContext context, [String? text]) {
    final hud = ProgressHUD.of(context)!;
    text == null ? hud.show() : hud.showWithText(text);
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), hud.dismiss);
  }

  void _showLoading() {
    ProgressHud.showLoading(text: 'Đang tải');
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), ProgressHud.dismiss);
  }

  void _showProgress() {
    ProgressHud.show(ProgressHudType.progress, '0%');
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 25), (timer) {
      if (timer.tick < 100) {
        ProgressHud.updateProgress(timer.tick / 100, '${timer.tick}%');
      } else {
        timer.cancel();
        ProgressHud.showAndDismiss(ProgressHudType.success, 'Hoàn tất');
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Progress HUD')),
        body: ProgressHUD(
          child: ProgressHud(
            // The static calls only reach the one HUD that says it is global.
            isGlobalHud: true,
            child: Builder(
              builder: (context) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _Section('MTProgressHub của app', {
                    'Gửi thành công': () => _run(succeeds: true),
                    'Gửi bị lỗi': () => _run(succeeds: false),
                    'Tải ảnh lên': _upload,
                  }),
                  _Section('Thư viện flutter_progress_hud', {
                    'Vòng xoay': () => _showSimple(context),
                    'Vòng xoay và chữ': () => _showSimple(context, 'Đang tải...'),
                  }),
                  _Section('Thư viện bmprogresshud', {
                    'Đang tải': _showLoading,
                    'Thành công': () =>
                        ProgressHud.showAndDismiss(ProgressHudType.success, 'Đã lưu'),
                    'Lỗi': () => ProgressHud.showAndDismiss(ProgressHudType.error, 'Mất kết nối'),
                    'Phần trăm': _showProgress,
                    'Thông báo ngắn': () => ProgressHud.showToast(text: 'Đã sao chép'),
                  }),
                ],
              ),
            ),
          ),
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.actions);

  final String title;
  final Map<String, VoidCallback> actions;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          for (final MapEntry(key: label, value: show) in actions.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton.tonal(onPressed: show, child: Text(label)),
            ),
        ],
      );
}
