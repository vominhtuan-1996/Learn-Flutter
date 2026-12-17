import 'package:flutter/material.dart';
import 'package:flutter_localization/flutter_localization.dart';
import 'package:learnflutter/app/localization/app_local_translate.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Checks for a Shorebird patch and reports each step through a MaterialBanner.
class OtaCheckTile extends StatefulWidget {
  const OtaCheckTile({super.key});

  @override
  State<OtaCheckTile> createState() => _OtaCheckTileState();
}

class _OtaCheckTileState extends State<OtaCheckTile> {
  static const _track = UpdateTrack.stable;

  final _updater = ShorebirdUpdater();
  bool _isChecking = false;

  Future<void> _checkForUpdate() async {
    setState(() => _isChecking = true);
    try {
      final status = await _updater.checkForUpdate(track: _track);
      if (!mounted) return;
      switch (status) {
        case UpdateStatus.upToDate:
          _showBanner('No update available on the ${_track.name} track.');
        case UpdateStatus.outdated:
          _showBanner(
            'Update available for the ${_track.name} track.',
            action:
                TextButton(onPressed: _download, child: const Text('Download')),
          );
        case UpdateStatus.restartRequired:
          _showRestartBanner();
        case UpdateStatus.unavailable:
          _showBanner('Shorebird is not available in this build.');
      }
    } catch (error) {
      debugPrint('Error checking for update: $error');
      if (mounted) _showBanner('Could not check for updates: $error');
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _download() async {
    _showBanner(
      'Downloading...',
      action: const SizedBox(
          height: 14, width: 14, child: CircularProgressIndicator()),
    );
    try {
      await _updater.update(track: _track);
      if (mounted) _showRestartBanner();
    } on UpdateException catch (error) {
      if (mounted) {
        _showBanner(
            'An error occurred while downloading the update: ${error.message}.');
      }
    }
  }

  void _showRestartBanner() =>
      _showBanner('A new patch is ready! Please restart your app.');

  void _showBanner(String message, {Widget? action}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentMaterialBanner()
      ..showMaterialBanner(
        MaterialBanner(
          content: Text(message),
          actions: [
            action ??
                TextButton(
                  onPressed: messenger.hideCurrentMaterialBanner,
                  child: const Text('Dismiss'),
                ),
          ],
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _isChecking ? null : _checkForUpdate,
      child: Text(AppLocaleTranslate.codePushPatch.getString(context)),
    );
  }
}
