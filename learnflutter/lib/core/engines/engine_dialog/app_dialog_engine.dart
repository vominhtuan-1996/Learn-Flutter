import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/models/dialog_config.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_base_widget.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/process_stepper_widget.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/multi_transfer_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/update_patch_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/transaction_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/otp_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/swipe_confirm_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/reward_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/biometric_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/amount_input_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/qr_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/timeline_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/rating_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/recipient_picker_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/bill_split_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/security_dialogs.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/onboarding_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/savings_goal_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/spending_insight_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/date_range_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/card_controls_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/loan_calculator_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/exchange_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/scratch_card_dialog.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/lucky_wheel_dialog.dart';
import 'package:learnflutter/core/utils/utils_helper.dart';
import 'package:learnflutter/shared/widgets/display/highlighted_text.dart';

/// AppDialogEngine – Engine trung tâm để hiển thị tất cả loại dialog.
///
/// Sử dụng [showGeneralDialog] với hiệu ứng Scale + Fade để tạo cảm giác premium.
class AppDialogEngine {
  AppDialogEngine._();

  /// Context global lấy từ `UtilsHelper.navigatorKey` — dùng cho các shortcut
  /// **context-free** (có thể gọi từ Cubit/Bloc/Repository mà không cần truyền
  /// `BuildContext`).
  static BuildContext get _globalContext =>
      UtilsHelper.navigatorKey.currentContext!;

  // ────────────────────────────────────────────
  // Context-free shortcuts (dùng navigatorKey)
  // Cho phép gọi từ Cubit / Repository không có BuildContext.
  // ────────────────────────────────────────────

  /// Shortcut context-free: hiển thị dialog thông tin.
  static Future<void> info(String message, {String title = 'Thông báo'}) =>
      showInfo(_globalContext, title: title, message: message);

  /// Shortcut context-free: hiển thị dialog thành công.
  static Future<void> success(String message, {String title = 'Thành công'}) =>
      showSuccess(_globalContext, title: title, message: message);

  /// Shortcut context-free: hiển thị dialog lỗi.
  static Future<void> error(String message, {String title = 'Lỗi'}) =>
      showError(_globalContext, title: title, message: message);

  /// Shortcut context-free: hiển thị dialog cảnh báo (2 nút).
  static Future<void> warning(
    String message, {
    String title = 'Cảnh báo',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) =>
      showWarning(
        _globalContext,
        title: title,
        message: message,
        onConfirm: onConfirm,
        onCancel: onCancel,
      );

  // ────────────────────────────────────────────
  // Public shortcut methods
  // ────────────────────────────────────────────

  /// Hiển thị dialog thông báo (màu xanh dương).
  static Future<void> showInfo(
    BuildContext context, {
    String title = 'Thông báo',
    required String message,
    Widget? contentWidget,
    String? confirmText,
    String? cancelText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    bool showCancelButton = false,
    bool barrierDismissible = true,
  }) {
    return show(
      context,
      config: AppDialogConfig(
        title: title,
        message: message,
        type: AppDialogType.info,
        contentWidget: contentWidget,
        confirmText: confirmText,
        cancelText: cancelText,
        onConfirm: onConfirm,
        onCancel: onCancel,
        showCancelButton: showCancelButton,
        barrierDismissible: barrierDismissible,
      ),
    );
  }

  /// Hiển thị dialog thông báo với nội dung có chứa từ khóa được highlight (nhấn mạnh).
  static Future<void> showHighlightMessage(
    BuildContext context, {
    String title = 'Thông báo',
    required String message,
    required Map<String, TextStyle> highlights,
    String? confirmText,
    String? cancelText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    bool showCancelButton = false,
    bool barrierDismissible = true,
  }) {
    return show(
      context,
      config: AppDialogConfig(
        title: title,
        message: '', // Để trống vì chúng ta sử dụng contentWidget
        type: AppDialogType.info,
        contentWidget: HighlightedText(
          message: message,
          highlights: highlights,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF94A3B8)
                : const Color(0xFF4B5563),
            height: 1.6,
          ),
        ),
        confirmText: confirmText,
        cancelText: cancelText,
        onConfirm: onConfirm,
        onCancel: onCancel,
        showCancelButton: showCancelButton,
        barrierDismissible: barrierDismissible,
      ),
    );
  }

  /// Hiển thị dialog lỗi (màu đỏ).
  static Future<void> showError(
    BuildContext context, {
    String title = 'Lỗi',
    required String message,
    Widget? contentWidget,
    String? confirmText,
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    return show(
      context,
      config: AppDialogConfig(
        title: title,
        message: message,
        type: AppDialogType.error,
        contentWidget: contentWidget,
        confirmText: confirmText ?? 'Đóng',
        onConfirm: onConfirm,
        showCancelButton: false,
        barrierDismissible: barrierDismissible,
      ),
    );
  }

  /// Hiển thị dialog thành công (màu xanh lá).
  static Future<void> showSuccess(
    BuildContext context, {
    String title = 'Thành công',
    required String message,
    Widget? contentWidget,
    String? confirmText,
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    return show(
      context,
      config: AppDialogConfig(
        title: title,
        message: message,
        type: AppDialogType.success,
        contentWidget: contentWidget,
        confirmText: confirmText ?? 'Tuyệt vời!',
        onConfirm: onConfirm,
        showCancelButton: false,
        barrierDismissible: barrierDismissible,
      ),
    );
  }

  /// Hiển thị dialog cảnh báo (màu cam).
  static Future<void> showWarning(
    BuildContext context, {
    String title = 'Cảnh báo',
    required String message,
    Widget? contentWidget,
    String? confirmText,
    String? cancelText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    bool showCancelButton = true,
    bool barrierDismissible = false,
  }) {
    return show(
      context,
      config: AppDialogConfig(
        title: title,
        message: message,
        type: AppDialogType.warning,
        contentWidget: contentWidget,
        confirmText: confirmText ?? 'Xác nhận',
        cancelText: cancelText ?? 'Huỷ',
        onConfirm: onConfirm,
        onCancel: onCancel,
        showCancelButton: showCancelButton,
        barrierDismissible: barrierDismissible,
      ),
    );
  }

  // ────────────────────────────────────────────
  // Core methods
  // ────────────────────────────────────────────

  /// Phương thức cốt lõi – hiển thị dialog với [AppDialogConfig].
  /// Tất cả các shortcut method đều gọi qua đây.
  static Future<void> show(
    BuildContext context, {
    required AppDialogConfig config,
  }) {
    return showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.55),
      barrierDismissible: config.barrierDismissible,
      barrierLabel: 'app_dialog',
      transitionDuration: const Duration(milliseconds: 320),
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        // Curve cho enter
        final curvedAnim = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOut),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(curvedAnim),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return DialogBaseWidget(config: config);
      },
    );
  }

  /// Hiển thị dialog **cập nhật bản vá (hot patch / code push)** kiểu premium
  /// — header gradient, changelog cuộn, nút progress tích hợp.
  ///
  /// Context-free (dùng `navigatorKey`), có thể gọi từ Cubit/Service.
  ///
  /// - [version]       : chuỗi version hiển thị (vd `"1.2.3"`).
  /// - [changelog]     : danh sách bullet thay đổi.
  /// - [onUpdate]      : callback khi user bấm "Cập nhật ngay".
  /// - [progress]      : tiến độ ban đầu (0..1).
  /// - [isDownloading] : trạng thái đang tải lúc mở.
  /// - [showSimulator] / [autoSimulate] : flag mô phỏng tiến trình (demo).
  static Future<void> showUpdatePatch({
    required String version,
    required List<String> changelog,
    required VoidCallback onUpdate,
    double progress = 0.0,
    bool isDownloading = false,
    bool showSimulator = false,
    bool autoSimulate = false,
  }) {
    return showGeneralDialog(
      context: _globalContext,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.6),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, anim1, anim2) => const SizedBox.shrink(),
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: Curves.easeInOutBack.transform(anim1.value),
          child: FadeTransition(
            opacity: anim1,
            child: AppUpdatePatchDialog(
              version: version,
              changelog: changelog,
              onUpdate: onUpdate,
              progress: progress,
              isDownloading: isDownloading,
              showSimulator: showSimulator,
              autoSimulate: autoSimulate,
            ),
          ),
        );
      },
    );
  }

  /// Dialog **giao dịch thành công** — check tự vẽ + sparkle burst, nút Chia sẻ tuỳ chọn.
  static Future<void> showTransactionSuccess(
    BuildContext context, {
    required num amount,
    String currency = '₫',
    String? title,
    String? subtitle,
    String? message,
    List<(String, String)> details = const [],
    String? transactionId,
    Color? accentColor,
    VoidCallback? onDone,
    VoidCallback? onShare,
    bool shareReceiptImage = false,
    bool showConfetti = true,
    bool enableTilt = true,
    Duration? autoCloseAfter,
    bool playSound = true,
    bool haptics = true,
    bool swipeToDismiss = true,
  }) =>
      showTransaction(
        context,
        dialog: AppTransactionDialog(
          status: AppTransactionStatus.success,
          amount: amount,
          currency: currency,
          title: title,
          subtitle: subtitle,
          message: message,
          details: details,
          transactionId: transactionId,
          accentColor: accentColor,
          onDone: onDone,
          onShare: onShare,
          showConfetti: showConfetti,
          enableTilt: enableTilt,
          shareReceiptImage: shareReceiptImage,
          autoCloseAfter: autoCloseAfter,
          playSound: playSound,
          haptics: haptics,
          swipeToDismiss: swipeToDismiss,
        ),
      );

  /// Dialog **giao dịch thất bại** — X tự vẽ + rung lắc, [reason] trong khung đỏ,
  /// nút Thử lại khi có [onRetry].
  static Future<void> showTransactionFailed(
    BuildContext context, {
    required num amount,
    String? reason,
    String currency = '₫',
    String? title,
    String? subtitle,
    List<(String, String)> details = const [],
    String? transactionId,
    VoidCallback? onDone,
    VoidCallback? onRetry,
    bool enableTilt = true,
    Duration? autoCloseAfter,
    bool playSound = true,
    bool haptics = true,
    bool swipeToDismiss = true,
  }) =>
      showTransaction(
        context,
        dialog: AppTransactionDialog(
          status: AppTransactionStatus.failed,
          autoCloseAfter: autoCloseAfter,
          playSound: playSound,
          haptics: haptics,
          swipeToDismiss: swipeToDismiss,
          amount: amount,
          message: reason,
          currency: currency,
          title: title,
          subtitle: subtitle,
          details: details,
          transactionId: transactionId,
          onDone: onDone,
          onRetry: onRetry,
          enableTilt: enableTilt,
        ),
      );

  /// Dialog **giao dịch đang xử lý** — đồng hồ chạy + vòng xoay, [message] mặc định
  /// báo kết quả sẽ được thông báo sau.
  ///
  /// Truyền [result] để dialog tự morph sang thành công / thất bại khi Future hoàn tất
  /// (Future lỗi → giữ pending + nhắc kiểm tra lịch sử, không kết luận thất bại).
  static Future<void> showTransactionPending(
    BuildContext context, {
    required num amount,
    String? message =
        'Giao dịch đang được ngân hàng xử lý. Kết quả sẽ được thông báo cho bạn trong ít phút.',
    String currency = '₫',
    String? title,
    String? subtitle,
    List<(String, String)> details = const [],
    String? transactionId,
    VoidCallback? onDone,
    VoidCallback? onShare,
    VoidCallback? onRetry,
    Future<AppTransactionResult>? result,
    bool shareReceiptImage = false,
    bool enableTilt = true,
    Duration? autoCloseAfter,
    bool playSound = true,
    bool haptics = true,
    bool swipeToDismiss = true,
  }) =>
      showTransaction(
        context,
        dialog: AppTransactionDialog(
          status: AppTransactionStatus.pending,
          result: result,
          shareReceiptImage: shareReceiptImage,
          autoCloseAfter: autoCloseAfter,
          playSound: playSound,
          haptics: haptics,
          swipeToDismiss: swipeToDismiss,
          onShare: onShare,
          onRetry: onRetry,
          amount: amount,
          message: message,
          currency: currency,
          title: title,
          subtitle: subtitle,
          details: details,
          transactionId: transactionId,
          onDone: onDone,
          enableTilt: enableTilt,
        ),
      );

  /// Hiển thị một [AppTransactionDialog] tuỳ biến hoàn toàn.
  static Future<void> showTransaction(
    BuildContext context, {
    required AppTransactionDialog dialog,
  }) {
    return showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      barrierDismissible: false,
      barrierLabel: 'app_transaction_dialog',
      // Entrance (3D flip, icon, sparkle) is animated inside the widget.
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (ctx, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (ctx, _, __) => dialog,
    );
  }

  /// Dialog **xác nhận trượt** trước thanh toán. Trả `true` khi đã xác nhận.
  static Future<bool> showSwipeConfirm(
    BuildContext context, {
    required num amount,
    String currency = '₫',
    String title = 'Xác nhận thanh toán',
    List<(String, String)> details = const [],
    String swipeText = 'Trượt để xác nhận',
    Future<bool> Function()? onConfirm,
    Color accentColor = const Color(0xFF2563EB),
    bool playSound = true,
    bool haptics = true,
  }) async =>
      await _showPop<bool>(
        context,
        AppSwipeConfirmDialog(
          amount: amount,
          currency: currency,
          title: title,
          details: details,
          swipeText: swipeText,
          onConfirm: onConfirm,
          accentColor: accentColor,
          playSound: playSound,
          haptics: haptics,
        ),
      ) ??
      false;

  /// Dialog **nhập OTP / PIN**. Trả `true` khi [onVerify] chấp nhận mã.
  static Future<bool> showOtp(
    BuildContext context, {
    required Future<bool> Function(String code) onVerify,
    String title = 'Xác thực OTP',
    String? subtitle,
    int length = 6,
    bool obscure = false,
    Future<void> Function()? onResend,
    Duration resendAfter = const Duration(seconds: 60),
    int maxAttempts = 5,
    Color accentColor = const Color(0xFF2563EB),
    bool playSound = true,
    bool haptics = true,
  }) async =>
      await _showPop<bool>(
        context,
        AppOtpDialog(
          onVerify: onVerify,
          title: title,
          subtitle: subtitle,
          length: length,
          obscure: obscure,
          onResend: onResend,
          resendAfter: resendAfter,
          maxAttempts: maxAttempts,
          accentColor: accentColor,
          playSound: playSound,
          haptics: haptics,
        ),
      ) ??
      false;

  /// Dialog **sinh trắc học** (Face ID / vân tay) — [authenticate] thực hiện xác thực thật.
  static Future<AppBiometricResult> showBiometric(
    BuildContext context, {
    required Future<bool> Function() authenticate,
    AppBiometricType type = AppBiometricType.face,
    String? title,
    String subtitle = 'Xác thực để xác nhận giao dịch',
    String fallbackText = 'Dùng mã PIN',
    int maxAttempts = 3,
    Color accentColor = const Color(0xFF2563EB),
    bool playSound = true,
    bool haptics = true,
  }) async =>
      await _showPop<AppBiometricResult>(
        context,
        AppBiometricDialog(
          authenticate: authenticate,
          type: type,
          title: title,
          subtitle: subtitle,
          fallbackText: fallbackText,
          maxAttempts: maxAttempts,
          accentColor: accentColor,
          playSound: playSound,
          haptics: haptics,
        ),
      ) ??
      AppBiometricResult.cancelled;

  /// Dialog **phần thưởng / hoàn tiền** — hộp quà mở ra, xu bung, số tiền đếm tăng.
  static Future<void> showReward(
    BuildContext context, {
    required num amount,
    String currency = '₫',
    String title = 'Chúc mừng!',
    String subtitle = 'Bạn nhận được hoàn tiền',
    String claimText = 'Nhận ngay',
    bool autoOpen = false,
    Color accentColor = const Color(0xFFF59E0B),
    VoidCallback? onClaim,
    bool playSound = true,
    bool haptics = true,
  }) =>
      _showPop<void>(
        context,
        AppRewardDialog(
          amount: amount,
          currency: currency,
          title: title,
          subtitle: subtitle,
          claimText: claimText,
          autoOpen: autoOpen,
          accentColor: accentColor,
          onClaim: onClaim,
          playSound: playSound,
          haptics: haptics,
        ),
      );

  /// Dialog **nhập số tiền** bằng bàn phím số riêng. Trả số tiền, `null` khi huỷ.
  static Future<int?> showAmountInput(
    BuildContext context, {
    String title = 'Nhập số tiền',
    int? initialAmount,
    num? balance,
    num min = 1000,
    num? max,
    List<int> quickAmounts = const [100000, 500000, 1000000, 2000000],
    String currency = '₫',
    String confirmText = 'Tiếp tục',
    bool showInWords = true,
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<int>(
        context,
        AppAmountInputDialog(
          title: title,
          initialAmount: initialAmount,
          balance: balance,
          min: min,
          max: max,
          quickAmounts: quickAmounts,
          currency: currency,
          confirmText: confirmText,
          showInWords: showInWords,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **mã QR** thanh toán / nhận tiền — tia quét, đếm ngược hết hạn, làm mới, chia sẻ.
  static Future<void> showQr(
    BuildContext context, {
    required String data,
    String title = 'Mã QR nhận tiền',
    String? accountName,
    String? accountNumber,
    num? amount,
    String currency = '₫',
    Duration? expiresIn,
    Future<String> Function()? onRefresh,
    ImageProvider? logo,
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<void>(
        context,
        AppQrDialog(
          data: data,
          title: title,
          accountName: accountName,
          accountNumber: accountNumber,
          amount: amount,
          currency: currency,
          expiresIn: expiresIn,
          onRefresh: onRefresh,
          logo: logo,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **timeline giao dịch** cập nhật realtime từ [events].
  /// Trả `true` hoàn tất, `false` có bước lỗi, `null` nếu đóng giữa chừng.
  static Future<bool?> showTimeline(
    BuildContext context, {
    required List<AppTimelineStep> steps,
    required Stream<AppTimelineEvent> events,
    String title = 'Tiến trình giao dịch',
    Color accentColor = const Color(0xFF2563EB),
    bool playSound = true,
    bool haptics = true,
  }) =>
      _showPop<bool>(
        context,
        AppTimelineDialog(
          steps: steps,
          events: events,
          title: title,
          accentColor: accentColor,
          playSound: playSound,
          haptics: haptics,
        ),
      );

  /// Dialog **đánh giá** — mặt biến hình theo sao, tag gợi ý, góp ý. Trả số sao hoặc `null`.
  static Future<int?> showRating(
    BuildContext context, {
    String title = 'Bạn thấy trải nghiệm thế nào?',
    String subtitle = 'Đánh giá giúp chúng tôi phục vụ bạn tốt hơn',
    Future<void> Function(int rating, List<String> tags, String? comment)?
        onSubmit,
    List<String> lowTags = const ['Chậm', 'Khó dùng', 'Bị lỗi', 'Phí cao'],
    List<String> highTags = const [
      'Nhanh chóng',
      'Dễ dùng',
      'Giao diện đẹp',
      'An toàn',
    ],
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<int>(
        context,
        AppRatingDialog(
          title: title,
          subtitle: subtitle,
          onSubmit: onSubmit,
          lowTags: lowTags,
          highTags: highTags,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **chọn người nhận** — tìm không dấu, gần đây, yêu thích (vuốt để đánh dấu).
  static Future<AppRecipient?> showRecipientPicker(
    BuildContext context, {
    required List<AppRecipient> recipients,
    List<AppRecipient> recent = const [],
    String title = 'Chọn người nhận',
    void Function(AppRecipient recipient, bool favorite)? onFavoriteChanged,
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<AppRecipient>(
        context,
        AppRecipientPickerDialog(
          recipients: recipients,
          recent: recent,
          title: title,
          onFavoriteChanged: onFavoriteChanged,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **chia hoá đơn** — chia đều / tuỳ chỉnh, donut chart. Trả các phần chia hoặc `null`.
  static Future<List<AppSplitShare>?> showBillSplit(
    BuildContext context, {
    required int total,
    required List<String> people,
    String title = 'Chia hoá đơn',
    String currency = '₫',
    String confirmText = 'Gửi yêu cầu',
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<List<AppSplitShare>>(
        context,
        AppBillSplitDialog(
          total: total,
          people: people,
          title: title,
          currency: currency,
          confirmText: confirmText,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **phiên sắp hết hạn** — vòng đếm ngược, tự trả `expired` khi về 0.
  static Future<AppSessionAction> showSessionTimeout(
    BuildContext context, {
    Duration countdown = const Duration(seconds: 60),
    String title = 'Phiên sắp hết hạn',
    Future<bool> Function()? onStay,
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) async =>
      await _showPop<AppSessionAction>(
        context,
        AppSessionTimeoutDialog(
          countdown: countdown,
          title: title,
          onStay: onStay,
          accentColor: accentColor,
          haptics: haptics,
        ),
      ) ??
      AppSessionAction.logout;

  /// Dialog **đăng nhập lạ** — `true` "Đây là tôi", `false` "Không phải tôi" (giữ 1s để xác nhận).
  static Future<bool?> showSecurityAlert(
    BuildContext context, {
    required String device,
    String? location,
    DateTime? time,
    String? ip,
    String title = 'Phát hiện đăng nhập lạ',
    bool haptics = true,
  }) =>
      _showPop<bool>(
        context,
        AppSecurityAlertDialog(
          device: device,
          location: location,
          time: time,
          ip: ip,
          title: title,
          haptics: haptics,
        ),
      );

  /// Dialog **giới thiệu tính năng** nhiều trang. `true` khi xem hết, `false` khi bỏ qua.
  static Future<bool> showOnboarding(
    BuildContext context, {
    required List<AppOnboardingPage> pages,
    bool haptics = true,
  }) async =>
      await _showPop<bool>(
        context,
        AppOnboardingDialog(pages: pages, haptics: haptics),
      ) ??
      false;

  /// Dialog **mục tiêu tiết kiệm** — hũ nước sóng, nạp nhanh, huy hiệu mốc.
  /// Trả tổng đã nạp trong lần mở, `null` nếu không nạp.
  static Future<int?> showSavingsGoal(
    BuildContext context, {
    required String goalName,
    required int target,
    required int saved,
    IconData icon = Icons.beach_access_rounded,
    List<int> quickDeposits = const [50000, 100000, 200000, 500000],
    Future<bool> Function(int amount)? onDeposit,
    Color accentColor = const Color(0xFF0EA5E9),
    bool playSound = true,
    bool haptics = true,
  }) =>
      _showPop<int>(
        context,
        AppSavingsGoalDialog(
          goalName: goalName,
          target: target,
          saved: saved,
          icon: icon,
          quickDeposits: quickDeposits,
          onDeposit: onDeposit,
          accentColor: accentColor,
          playSound: playSound,
          haptics: haptics,
        ),
      );

  /// Dialog **tổng kết chi tiêu** — donut / cột, so sánh kỳ trước theo danh mục.
  static Future<void> showSpendingInsight(
    BuildContext context, {
    required List<AppSpendingCategory> categories,
    String periodLabel = 'Tháng này',
    String currency = '₫',
    bool haptics = true,
  }) =>
      _showPop<void>(
        context,
        AppSpendingInsightDialog(
          categories: categories,
          periodLabel: periodLabel,
          currency: currency,
          haptics: haptics,
        ),
      );

  /// Dialog **chọn khoảng ngày** — lịch Thứ 2 đầu tuần, dải highlight, preset nhanh.
  static Future<DateTimeRange?> showDateRange(
    BuildContext context, {
    DateTimeRange? initialRange,
    DateTime? firstDate,
    DateTime? lastDate,
    List<AppDateRangePreset>? presets,
    String title = 'Chọn khoảng thời gian',
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<DateTimeRange>(
        context,
        AppDateRangeDialog(
          initialRange: initialRange,
          firstDate: firstDate,
          lastDate: lastDate,
          presets: presets,
          title: title,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **quản lý thẻ** — lật 3D xem CVV, hiện số thẻ (qua [authenticate]), khoá thẻ, hạn mức.
  static Future<AppCardSettings?> showCardControls(
    BuildContext context, {
    required AppCardInfo card,
    bool frozen = false,
    int limit = 10000000,
    int maxLimit = 50000000,
    int? spentThisMonth,
    Future<bool> Function()? authenticate,
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<AppCardSettings>(
        context,
        AppCardControlsDialog(
          card: card,
          frozen: frozen,
          limit: limit,
          maxLimit: maxLimit,
          spentThisMonth: spentThisMonth,
          authenticate: authenticate,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **tính khoản vay** — slider số tiền / lãi suất, kỳ hạn, lịch trả nợ.
  static Future<AppLoanQuote?> showLoanCalculator(
    BuildContext context, {
    int minAmount = 5000000,
    int maxAmount = 500000000,
    int initialAmount = 50000000,
    List<int> terms = const [6, 12, 18, 24, 36, 48, 60],
    int initialTerm = 12,
    double initialRate = 12,
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<AppLoanQuote>(
        context,
        AppLoanCalculatorDialog(
          minAmount: minAmount,
          maxAmount: maxAmount,
          initialAmount: initialAmount,
          terms: terms,
          initialTerm: initialTerm,
          initialRate: initialRate,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **quy đổi ngoại tệ** — đảo chiều lật 3D, tỷ giá live, sparkline 7 ngày.
  static Future<void> showExchange(
    BuildContext context, {
    required List<AppCurrency> currencies,
    String from = 'USD',
    String to = 'VND',
    double initialAmount = 100,
    Stream<Map<String, double>>? rates,
    Map<String, List<double>> history = const {},
    Color accentColor = const Color(0xFF2563EB),
    bool haptics = true,
  }) =>
      _showPop<void>(
        context,
        AppExchangeDialog(
          currencies: currencies,
          from: from,
          to: to,
          initialAmount: initialAmount,
          rates: rates,
          history: history,
          accentColor: accentColor,
          haptics: haptics,
        ),
      );

  /// Dialog **thẻ cào** — cào lớp bạc, tự lộ khi đủ [revealThreshold].
  static Future<void> showScratchCard(
    BuildContext context, {
    String title = 'Cào để nhận quà',
    String prizeText = 'Bạn nhận được 20.000 ₫',
    Widget? prize,
    double revealThreshold = 0.6,
    VoidCallback? onRevealed,
    Color accentColor = const Color(0xFFF59E0B),
    bool playSound = true,
    bool haptics = true,
  }) =>
      _showPop<void>(
        context,
        AppScratchCardDialog(
          title: title,
          prizeText: prizeText,
          prize: prize,
          revealThreshold: revealThreshold,
          onRevealed: onRevealed,
          accentColor: accentColor,
          playSound: playSound,
          haptics: haptics,
        ),
      );

  /// Dialog **vòng quay may mắn** — kết quả do [pickWinner] (server) quyết định.
  /// Trả index ô trúng, hoặc `null` nếu đóng trước khi nhận.
  static Future<int?> showLuckyWheel(
    BuildContext context, {
    required List<AppWheelSegment> segments,
    Future<int> Function()? pickWinner,
    String title = 'Vòng quay may mắn',
    Color accentColor = const Color(0xFFDC2626),
    bool playSound = true,
    bool haptics = true,
  }) =>
      _showPop<int>(
        context,
        AppLuckyWheelDialog(
          segments: segments,
          pickWinner: pickWinner,
          title: title,
          accentColor: accentColor,
          playSound: playSound,
          haptics: haptics,
        ),
      );

  /// Shared presenter for the confirm / reward dialogs: fade + soft scale, not dismissible
  /// by tapping outside (money flows shouldn't close by accident).
  static Future<T?> _showPop<T>(BuildContext context, Widget dialog) {
    return showGeneralDialog<T>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      barrierDismissible: false,
      barrierLabel: 'app_engine_dialog',
      transitionDuration: const Duration(milliseconds: 280),
      transitionBuilder: (ctx, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0)
              .animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
          child: child,
        ),
      ),
      pageBuilder: (ctx, _, __) => dialog,
    );
  }

  /// Hiển thị stepper tiến trình nhiều bước với cấu hình linh hoạt dạng config.
  static Future<void> showStepper(
    BuildContext context, {
    required List<AppProcessStepConfig> steps,
    String title = 'Tiến trình xử lý',
    String Function(List<dynamic> results)? summaryTitleBuilder,
    List<String> Function(List<dynamic> results)? summaryNotesBuilder,
    VoidCallback? onAllCompleted,
    bool barrierDismissible = false,
  }) {
    return showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.55),
      barrierDismissible: barrierDismissible,
      barrierLabel: 'app_stepper_dialog',
      transitionDuration: const Duration(milliseconds: 320),
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        final curvedAnim = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOut),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(curvedAnim),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: AppProcessStepperWidget(
              steps: steps,
              title: title,
              summaryTitleBuilder: summaryTitleBuilder,
              summaryNotesBuilder: summaryNotesBuilder,
              onAllCompleted: onAllCompleted,
            ),
          ),
        );
      },
    );
  }

  /// Hiển thị dialog tải xuống nhiều tệp cùng lúc (Multi-file Download)
  static Future<void> showMultiDownload(
    BuildContext context, {
    required List<AppTransferFileConfig> files,
    String title = 'Tải xuống tệp tin',
    VoidCallback? onCompleted,
    VoidCallback? onCanceled,
  }) {
    return _showTransferDialog(
      context,
      files: files,
      type: AppTransferType.download,
      title: title,
      onCompleted: onCompleted,
      onCanceled: onCanceled,
    );
  }

  /// Hiển thị dialog tải lên nhiều tệp cùng lúc (Multi-file Upload)
  static Future<void> showMultiUpload(
    BuildContext context, {
    required List<AppTransferFileConfig> files,
    String title = 'Tải lên tệp tin',
    VoidCallback? onCompleted,
    VoidCallback? onCanceled,
  }) {
    return _showTransferDialog(
      context,
      files: files,
      type: AppTransferType.upload,
      title: title,
      onCompleted: onCompleted,
      onCanceled: onCanceled,
    );
  }

  static Future<void> _showTransferDialog(
    BuildContext context, {
    required List<AppTransferFileConfig> files,
    required AppTransferType type,
    required String title,
    VoidCallback? onCompleted,
    VoidCallback? onCanceled,
  }) {
    return showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.55),
      barrierDismissible: false,
      barrierLabel: 'app_transfer_dialog',
      transitionDuration: const Duration(milliseconds: 320),
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        final curvedAnim = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOut),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(curvedAnim),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: AppMultiTransferDialog(
            files: files,
            type: type,
            title: title,
            onCompleted: onCompleted,
            onCanceled: onCanceled,
          ),
        );
      },
    );
  }
}
