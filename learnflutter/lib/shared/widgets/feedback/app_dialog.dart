import 'dart:async';

import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';

/// Thin facade over [AppDialogEngine] so the app has **one** dialog look.
/// Same API and return values as before; new code can call the engine directly.
class AppDialog {
  AppDialog._();

  /// `true` = confirm, `false` = cancel, `null` = dismissed another way.
  static Future<bool?> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Xác nhận',
    String cancelLabel = 'Huỷ',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    final result = Completer<bool?>();
    AppDialogEngine.show(
      context,
      config: AppDialogConfig(
        title: title,
        message: message,
        type: AppDialogType.warning,
        confirmText: confirmLabel,
        cancelText: cancelLabel,
        showCancelButton: true,
        barrierDismissible: false,
        onConfirm: () {
          onConfirm?.call();
          if (!result.isCompleted) result.complete(true);
        },
        onCancel: () {
          onCancel?.call();
          if (!result.isCompleted) result.complete(false);
        },
      ),
    ).whenComplete(() {
      if (!result.isCompleted) result.complete(null);
    });
    return result.future;
  }

  static Future<void> alert(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Đóng',
    VoidCallback? onConfirm,
  }) =>
      AppDialogEngine.showInfo(
        context,
        title: title,
        message: message,
        confirmText: confirmLabel,
        onConfirm: onConfirm,
      );

  static Future<T?> custom<T>(
    BuildContext context, {
    required Widget child,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: child,
      ),
    );
  }
}
