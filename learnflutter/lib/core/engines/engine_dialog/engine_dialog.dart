/// Engine Dialog – Bộ dialog & snackbar chuẩn hóa cho toàn dự án.
///
/// ## Import duy nhất:
/// ```dart
/// import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';
/// ```
///
/// ## Dialog shortcuts (cần context):
/// ```dart
/// AppDialogEngine.showInfo(context, message: '...');
/// AppDialogEngine.showError(context, message: '...');
/// AppDialogEngine.showSuccess(context, message: '...');
/// AppDialogEngine.showWarning(context, message: '...');
/// AppDialogEngine.show(context, config: AppDialogConfig(...));
/// ```
///
/// ## Context-free shortcuts (dùng navigatorKey, gọi từ Cubit/Repo OK):
/// ```dart
/// AppDialogEngine.info('...');
/// AppDialogEngine.success('...');
/// AppDialogEngine.error('...');
/// AppDialogEngine.warning('...', onConfirm: () {});
/// AppDialogEngine.showUpdatePatch(version: '1.2.3', changelog: [...], onUpdate: () {});
/// AppDialogEngine.showTransactionSuccess(context, amount: 1250000, details: [('Người nhận', 'A')]);
/// AppDialogEngine.showTransactionFailed(context, amount: 1250000, reason: 'Số dư không đủ', onRetry: () {});
/// AppDialogEngine.showTransactionPending(context, amount: 1250000, result: api.confirm()); // morph khi có kết quả
/// final ok = await AppDialogEngine.showSwipeConfirm(context, amount: 1250000, details: [...]);
/// final otpOk = await AppDialogEngine.showOtp(context, onVerify: (code) => api.verify(code));
/// final bio = await AppDialogEngine.showBiometric(context, authenticate: () => localAuth.authenticate(...));
/// AppDialogEngine.showReward(context, amount: 15000);
/// final amount = await AppDialogEngine.showAmountInput(context, balance: 5000000);
/// AppDialogEngine.showQr(context, data: vietQr, expiresIn: Duration(minutes: 5), onRefresh: api.newQr);
/// final ok = await AppDialogEngine.showTimeline(context, steps: [...], events: api.statusStream());
/// final stars = await AppDialogEngine.showRating(context, onSubmit: api.sendRating);
/// final who = await AppDialogEngine.showRecipientPicker(context, recipients: [...], recent: [...]);
/// final shares = await AppDialogEngine.showBillSplit(context, total: 900000, people: ['Bạn', 'An', 'Bình']);
/// final action = await AppDialogEngine.showSessionTimeout(context, onStay: auth.refresh);
/// final isMe = await AppDialogEngine.showSecurityAlert(context, device: 'iPhone 15 Pro', location: 'Hà Nội');
/// final done = await AppDialogEngine.showOnboarding(context, pages: [...]);
/// final added = await AppDialogEngine.showSavingsGoal(context, goalName: 'Du lịch', target: 20000000, saved: 8500000);
/// AppDialogEngine.showSpendingInsight(context, categories: [...]);
/// final range = await AppDialogEngine.showDateRange(context, presets: AppDateRangePreset.defaults);
/// final settings = await AppDialogEngine.showCardControls(context, card: card, authenticate: () => ...);
/// final quote = await AppDialogEngine.showLoanCalculator(context);
/// AppDialogEngine.showExchange(context, currencies: [...], rates: api.rateStream());
/// AppDialogEngine.showScratchCard(context, prizeText: 'Voucher 50K');
/// final won = await AppDialogEngine.showLuckyWheel(context, segments: [...], pickWinner: api.spin);
/// ```
///
/// ## Snackbar shortcuts:
/// ```dart
/// AppSnackbarEngine.showInfo(context, message: '...');
/// AppSnackbarEngine.showError(context, message: '...');
/// AppSnackbarEngine.showSuccess(context, message: '...');
/// AppSnackbarEngine.showWarning(context, message: '...');
/// AppSnackbarEngine.show(context, config: AppSnackbarConfig(...));
/// ```
library;

export 'app_dialog_engine.dart';
export 'package:learnflutter/core/utils/vn_format.dart';
export 'package:learnflutter/shared/widgets/buttons/hold_to_confirm_button.dart';
export 'package:learnflutter/shared/widgets/buttons/app_swipe_button.dart';
export 'app_snackbar_engine.dart';
export 'models/dialog_config.dart';
export 'widgets/dialog_base_widget.dart';
export 'widgets/snackbar_base_widget.dart';
export 'widgets/process_stepper_widget.dart';
export 'widgets/multi_transfer_dialog.dart';
export 'widgets/update_patch_dialog.dart';
export 'widgets/transaction_dialog.dart';
export 'widgets/dialog_feedback.dart';
export 'widgets/otp_dialog.dart';
export 'widgets/swipe_confirm_dialog.dart';
export 'widgets/reward_dialog.dart';
export 'widgets/biometric_dialog.dart';
export 'widgets/amount_input_dialog.dart';
export 'widgets/qr_dialog.dart';
export 'widgets/timeline_dialog.dart';
export 'widgets/rating_dialog.dart';
export 'widgets/recipient_picker_dialog.dart';
export 'widgets/bill_split_dialog.dart';
export 'widgets/security_dialogs.dart';
export 'widgets/onboarding_dialog.dart';
export 'widgets/savings_goal_dialog.dart';
export 'widgets/spending_insight_dialog.dart';
export 'widgets/date_range_dialog.dart';
export 'widgets/card_controls_dialog.dart';
export 'widgets/loan_calculator_dialog.dart';
export 'widgets/exchange_dialog.dart';
export 'widgets/scratch_card_dialog.dart';
export 'widgets/lucky_wheel_dialog.dart';
