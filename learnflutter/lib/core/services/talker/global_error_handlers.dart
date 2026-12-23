import 'package:flutter/foundation.dart';
import 'package:learnflutter/core/services/talker/app_talker.dart';

/// Sends every error that nobody caught to [AppTalker] and the log file.
///
/// A crash reporter (Crashlytics, Sentry) belongs in [_report] once there is an account for it.
void installGlobalErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _report(details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _report(error, stack);
    return true;
  };
}

bool _isSaving = false;

void _report(Object error, StackTrace? stack) {
  AppTalker.instance.handle(error, stack, 'Lỗi chưa được bắt');
  if (_isSaving) return; // An error in every frame must not write a file in every frame.
  _isSaving = true;
  AppTalker.saveHistoryToFile().whenComplete(() => _isSaving = false);
}
