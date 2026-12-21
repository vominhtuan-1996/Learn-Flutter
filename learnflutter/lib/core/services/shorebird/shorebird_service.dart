import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:learnflutter/core/services/talker/app_talker.dart';
import 'package:restart_app/restart_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

enum OtaResult {
  /// Not a Shorebird release build (debug, web, desktop, plain flutter build).
  unavailable,

  /// Checked successfully less than [ShorebirdService.minCheckInterval] ago.
  skipped,
  upToDate,

  /// A patch is on disk and loads on the next cold start.
  readyToRestart,
  failed,
}

enum OtaPhase { idle, downloading, ready }

/// Checks for Shorebird patches and downloads them in the background. Has no
/// UI: listen to [phase], or use the [OtaResult] of a single check.
///
/// `auto_update` stays on in shorebird.yaml, so the engine also fetches patches
/// at launch. That still repairs a release whose Dart code crashes on startup.
class ShorebirdService {
  ShorebirdService._() : this.withDependencies(ShorebirdUpdater());

  @visibleForTesting
  ShorebirdService.withDependencies(this._updater,
      {DateTime Function() now = DateTime.now,
      this.pollInterval = const Duration(seconds: 2)})
      : _now = now;

  static final ShorebirdService instance = ShorebirdService._();

  static const Duration minCheckInterval = Duration(minutes: 15);

  static const int _maxPolls = 60;
  static const String _autoRestartKey = 'ota_auto_restarted_for';

  final Duration pollInterval;
  final ValueNotifier<OtaPhase> phase = ValueNotifier(OtaPhase.idle);
  final ShorebirdUpdater _updater;
  final DateTime Function() _now;
  DateTime? _lastCheck;
  Future<OtaResult>? _running;

  /// Never throws. Calls made during a check share its result. [force] ignores
  /// [minCheckInterval].
  Future<OtaResult> checkUpdate({bool force = false}) {
    if (!_updater.isAvailable) return Future.value(OtaResult.unavailable);
    final running = _running;
    if (running != null) return running;

    final last = _lastCheck;
    if (!force && last != null && _now().difference(last) < minCheckInterval) {
      return Future.value(OtaResult.skipped);
    }
    return _running = _checkAndDownload().whenComplete(() => _running = null);
  }

  /// The patch this process runs, or null for the plain release.
  Future<int?> currentPatchNumber() async {
    try {
      return (await _updater.readCurrentPatch())?.number;
    } on ReadPatchException catch (error, stackTrace) {
      AppTalker.instance.error('OTA patch read failed', error, stackTrace);
      return null;
    }
  }

  /// Whether the app may restart without asking. True once per patch, so a patch
  /// that never loads cannot put the app in a restart loop.
  Future<bool> claimAutoRestart() async {
    try {
      final next = (await _updater.readNextPatch())?.number ?? 0;
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getInt(_autoRestartKey) == next) return false;
      return await prefs.setInt(_autoRestartKey, next);
    } catch (error, stackTrace) {
      AppTalker.instance
          .error('OTA auto restart check failed', error, stackTrace);
      return false;
    }
  }

  /// A patch only loads in a new process. Android relaunches by itself. iOS has
  /// no API for that, so the app exits and posts a notification to reopen it.
  ///
  /// Returns false if the platform refused, e.g. notifications are off on iOS.
  Future<bool> restart() async {
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final result = await Restart.restartApp(
      mode: isIos ? RestartMode.notificationFallback : RestartMode.process,
      notificationTitle: 'Đã cập nhật xong',
      notificationBody: 'Bấm để mở lại ứng dụng.',
    );
    if (!result.success) {
      AppTalker.instance
          .warning('OTA restart refused: ${result.code} ${result.message}');
    }
    return result.success;
  }

  Future<OtaResult> _checkAndDownload() async {
    try {
      var status = await _updater.checkForUpdate();
      if (status == UpdateStatus.outdated) {
        phase.value = OtaPhase.downloading;
        status = await _download();
      }
      // Only after success, so a failure is retried on the next resume.
      _lastCheck = _now();
      AppTalker.instance.info('OTA status: ${status.name}');
      phase.value = status == UpdateStatus.restartRequired
          ? OtaPhase.ready
          : OtaPhase.idle;
      return switch (status) {
        UpdateStatus.restartRequired => OtaResult.readyToRestart,
        UpdateStatus.unavailable => OtaResult.unavailable,
        UpdateStatus.upToDate || UpdateStatus.outdated => OtaResult.upToDate,
      };
    } catch (error, stackTrace) {
      AppTalker.instance.error('OTA update failed', error, stackTrace);
      phase.value = OtaPhase.idle;
      return OtaResult.failed;
    }
  }

  /// `update()` also returns normally when the engine's own launch-time update
  /// is still running, so only a new check tells whether the patch is on disk.
  Future<UpdateStatus> _download() async {
    UpdateException? failure;
    try {
      await _updater.update();
    } on UpdateException catch (error) {
      failure = error;
    }
    var status = await _updater.checkForUpdate();
    if (failure != null && status == UpdateStatus.outdated) throw failure;
    for (var i = 0; status == UpdateStatus.outdated; i++) {
      if (i == _maxPolls) throw TimeoutException('OTA download did not finish');
      await Future<void>.delayed(pollInterval);
      status = await _updater.checkForUpdate();
    }
    return status;
  }
}
