import 'package:flutter/material.dart';
import 'package:flutter_localization/flutter_localization.dart';
import 'package:learnflutter/app/localization/app_local_translate.dart';
import 'package:learnflutter/core/services/shorebird/ota_update_card.dart';
import 'package:learnflutter/core/services/shorebird/shorebird_service.dart';

/// Runs the app's normal OTA check on demand and shows the result.
class OtaCheckTile extends StatefulWidget {
  const OtaCheckTile({super.key});

  @override
  State<OtaCheckTile> createState() => _OtaCheckTileState();
}

class _OtaCheckTileState extends State<OtaCheckTile> {
  bool _isChecking = false;
  int? _patch;

  @override
  void initState() {
    super.initState();
    _loadPatch();
  }

  Future<void> _loadPatch() async {
    final patch = await ShorebirdService.instance.currentPatchNumber();
    if (mounted) setState(() => _patch = patch);
  }

  Future<void> _check() async {
    setState(() => _isChecking = true);
    final result = await ShorebirdService.instance.checkUpdate(force: true);
    if (!mounted) return;
    setState(() => _isChecking = false);
    if (result == OtaResult.readyToRestart) {
      showOtaUpdateCard(context);
      return;
    }
    final message = switch (result) {
      OtaResult.unavailable => 'Bản build này không hỗ trợ Shorebird.',
      OtaResult.failed => 'Không cập nhật được. Kiểm tra mạng rồi thử lại.',
      _ => 'Đang dùng bản mới nhất.',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _isChecking ? null : _check,
      child: Text(_isChecking
          ? 'Đang kiểm tra...'
          : '${AppLocaleTranslate.codePushPatch.getString(context)}'
              '${_patch == null ? '' : ' #$_patch'}'),
    );
  }
}
