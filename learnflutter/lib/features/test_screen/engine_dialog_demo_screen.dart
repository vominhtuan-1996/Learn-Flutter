import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';
import 'package:learnflutter/core/engines/engine_bottom_sheet/engine_bottom_sheet.dart';
import 'package:learnflutter/shared/widgets/inputs/show_selector_widget/show_selector.dart';
import 'package:learnflutter/shared/models/option_model.dart';
import 'package:learnflutter/shared/models/load_more_model.dart';

/// EngineDialogDemoScreen – Màn hình demo toàn bộ bộ Engine Dialog.
///
/// Hiển thị tất cả các loại dialog và snackbar với các cấu hình khác nhau.
class EngineDialogDemoScreen extends StatelessWidget {
  const EngineDialogDemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Engine Dialog System',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE5E7EB), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── DIALOGS ─────────────────────────────────
            _SectionTitle(title: '🗂 Dialogs', subtitle: 'AppDialogEngine'),
            const SizedBox(height: 12),

            _DemoRow(children: [
              _DemoCard(
                label: 'Info',
                icon: Icons.info_rounded,
                color: const Color(0xFF3B82F6),
                onTap: () => AppDialogEngine.showInfo(
                  context,
                  title: 'Thông báo hệ thống',
                  message: 'Phiên làm việc của bạn sẽ hết hạn sau 5 phút. Vui lòng lưu dữ liệu trước khi tiếp tục.',
                ),
              ),
              _DemoCard(
                label: 'Error',
                icon: Icons.error_rounded,
                color: const Color(0xFFEF4444),
                onTap: () => AppDialogEngine.showError(
                  context,
                  title: 'Kết nối thất bại',
                  message: 'Không thể kết nối tới máy chủ. Vui lòng kiểm tra kết nối mạng và thử lại.',
                ),
              ),
              _DemoCard(
                label: 'Success',
                icon: Icons.check_circle_rounded,
                color: const Color(0xFF22C55E),
                onTap: () => AppDialogEngine.showSuccess(
                  context,
                  title: 'Thanh toán thành công!',
                  message: 'Đơn hàng #12345 của bạn đã được xác nhận. Chúng tôi sẽ giao hàng trong 2-3 ngày làm việc.',
                ),
              ),
              _DemoCard(
                label: 'Warning',
                icon: Icons.warning_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () => AppDialogEngine.showWarning(
                  context,
                  title: 'Xác nhận xoá',
                  message: 'Bạn có chắc muốn xoá tất cả dữ liệu? Hành động này không thể hoàn tác.',
                  showCancelButton: true,
                  onConfirm: () => debugPrint('✅ Đã xác nhận xoá'),
                  onCancel: () => debugPrint('❌ Đã huỷ'),
                ),
              ),
            ]),

            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Giao dịch',
                icon: Icons.receipt_long_rounded,
                color: const Color(0xFF16A34A),
                onTap: () => AppDialogEngine.showTransactionSuccess(
                  context,
                  amount: 1250000,
                  subtitle: 'Chuyển tiền tới NGUYEN VAN A',
                  details: const [
                    ('Người nhận', 'NGUYEN VAN A'),
                    ('Ngân hàng', 'Vietcombank • 0123 4567 89'),
                    ('Nội dung', 'Thanh toan tien nha thang 12'),
                    ('Phí giao dịch', 'Miễn phí'),
                    ('Thời gian', '16/12/2026 10:42'),
                  ],
                  transactionId: 'FT26350892341',
                  onShare: () => debugPrint('📤 Share receipt'),
                ),
              ),
              _DemoCard(
                label: 'Thanh toán',
                icon: Icons.qr_code_2_rounded,
                color: const Color(0xFF7C3AED),
                onTap: () => AppDialogEngine.showTransactionSuccess(
                  context,
                  amount: 89000,
                  title: 'Thanh toán thành công',
                  accentColor: const Color(0xFF7C3AED),
                  details: const [
                    ('Cửa hàng', 'The Coffee House - Q1'),
                    ('Phương thức', 'QR Pay'),
                  ],
                  transactionId: 'QR8812004',
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Thất bại',
                icon: Icons.cancel_rounded,
                color: const Color(0xFFDC2626),
                onTap: () => AppDialogEngine.showTransactionFailed(
                  context,
                  amount: 1250000,
                  reason: 'Số dư tài khoản không đủ để thực hiện giao dịch. Vui lòng nạp thêm tiền và thử lại.',
                  details: const [
                    ('Người nhận', 'NGUYEN VAN A'),
                    ('Thời gian', '16/12/2026 10:42'),
                  ],
                  transactionId: 'FT26350892342',
                  onRetry: () => debugPrint('🔁 Retry transaction'),
                ),
              ),
              _DemoCard(
                label: 'Đang xử lý',
                icon: Icons.hourglass_top_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () => AppDialogEngine.showTransactionPending(
                  context,
                  amount: 5000000,
                  details: const [
                    ('Người nhận', 'TRAN THI B'),
                    ('Ngân hàng', 'Techcombank • 1903 2211 xx'),
                    ('Thời gian', '16/12/2026 10:45'),
                  ],
                  transactionId: 'FT26350892343',
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Chờ → OK',
                icon: Icons.published_with_changes_rounded,
                color: const Color(0xFF16A34A),
                onTap: () => AppDialogEngine.showTransactionPending(
                  context,
                  amount: 2500000,
                  details: const [('Người nhận', 'LE VAN C')],
                  transactionId: 'FT26350892344',
                  onShare: () => debugPrint('📤 Share receipt'),
                  result: Future.delayed(
                    const Duration(seconds: 3),
                    () => const AppTransactionResult.success(),
                  ),
                ),
              ),
              _DemoCard(
                label: 'Chờ → Lỗi',
                icon: Icons.sync_problem_rounded,
                color: const Color(0xFFDC2626),
                onTap: () => AppDialogEngine.showTransactionPending(
                  context,
                  amount: 2500000,
                  details: const [('Người nhận', 'LE VAN C')],
                  transactionId: 'FT26350892345',
                  onRetry: () => debugPrint('🔁 Retry transaction'),
                  result: Future.delayed(
                    const Duration(seconds: 3),
                    () => const AppTransactionResult.failed(
                      message:
                          'Ngân hàng thụ hưởng từ chối giao dịch. Tiền chưa bị trừ khỏi tài khoản của bạn.',
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Tự đóng 5s',
                icon: Icons.timer_rounded,
                color: const Color(0xFF0EA5E9),
                onTap: () => AppDialogEngine.showTransactionSuccess(
                  context,
                  amount: 320000,
                  details: const [('Dịch vụ', 'Nạp tiền điện thoại')],
                  transactionId: 'TP26350001',
                  autoCloseAfter: const Duration(seconds: 5),
                ),
              ),
              _DemoCard(
                label: 'Share ảnh',
                icon: Icons.image_rounded,
                color: const Color(0xFF16A34A),
                onTap: () => AppDialogEngine.showTransactionSuccess(
                  context,
                  amount: 1250000,
                  subtitle: 'Chuyển tiền tới NGUYEN VAN A',
                  details: const [
                    ('Người nhận', 'NGUYEN VAN A'),
                    ('Ngân hàng', 'Vietcombank • 0123 4567 89'),
                  ],
                  transactionId: 'FT26350892346',
                  shareReceiptImage: true,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Trượt xác nhận',
                icon: Icons.swipe_right_alt_rounded,
                color: const Color(0xFF2563EB),
                onTap: () async {
                  final ok = await AppDialogEngine.showSwipeConfirm(
                    context,
                    amount: 1250000,
                    details: const [
                      ('Người nhận', 'NGUYEN VAN A'),
                      ('Phí', 'Miễn phí'),
                    ],
                    onConfirm: () =>
                        Future.delayed(const Duration(seconds: 1), () => true),
                  );
                  debugPrint('Swipe confirm: $ok');
                },
              ),
              _DemoCard(
                label: 'OTP (123456)',
                icon: Icons.password_rounded,
                color: const Color(0xFF7C3AED),
                onTap: () async {
                  final ok = await AppDialogEngine.showOtp(
                    context,
                    subtitle: 'Mã OTP đã được gửi tới số ***789',
                    resendAfter: const Duration(seconds: 15),
                    onResend: () async => debugPrint('📨 Resend OTP'),
                    onVerify: (code) => Future.delayed(
                        const Duration(milliseconds: 800),
                        () => code == '123456'),
                  );
                  debugPrint('OTP: $ok');
                },
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Face ID',
                icon: Icons.face_retouching_natural_rounded,
                color: const Color(0xFF0F172A),
                onTap: () async {
                  // Demo: lần đầu thất bại, lần sau thành công.
                  var attempt = 0;
                  final r = await AppDialogEngine.showBiometric(
                    context,
                    authenticate: () => Future.delayed(
                        const Duration(milliseconds: 1600),
                        () => attempt++ > 0),
                  );
                  debugPrint('Biometric: $r');
                },
              ),
              _DemoCard(
                label: 'Vân tay',
                icon: Icons.fingerprint_rounded,
                color: const Color(0xFFDB2777),
                onTap: () => AppDialogEngine.showBiometric(
                  context,
                  type: AppBiometricType.fingerprint,
                  authenticate: () => Future.delayed(
                      const Duration(milliseconds: 1800), () => true),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Hoàn tiền',
                icon: Icons.redeem_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () => AppDialogEngine.showReward(
                  context,
                  amount: 15000,
                ),
              ),
              _DemoCard(
                label: 'Flow đầy đủ',
                icon: Icons.account_tree_rounded,
                color: const Color(0xFF14B8A6),
                onTap: () => _runPaymentFlow(context),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Nhập tiền',
                icon: Icons.dialpad_rounded,
                color: const Color(0xFF2563EB),
                onTap: () async {
                  final amount = await AppDialogEngine.showAmountInput(
                    context,
                    balance: 5000000,
                    max: 3000000,
                  );
                  debugPrint('Amount: $amount');
                },
              ),
              _DemoCard(
                label: 'QR nhận tiền',
                icon: Icons.qr_code_rounded,
                color: const Color(0xFF0F766E),
                onTap: () => AppDialogEngine.showQr(
                  context,
                  data: '00020101021238570010A000000727012700069704360113012345678900208QRIBFTTA53037045802VN6304ABCD',
                  accountName: 'NGUYEN VAN A',
                  accountNumber: '0123 4567 89',
                  amount: 250000,
                  expiresIn: const Duration(seconds: 40),
                  onRefresh: () => Future.delayed(
                    const Duration(milliseconds: 800),
                    () => 'demo-qr-${DateTime.now().millisecondsSinceEpoch}',
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Timeline',
                icon: Icons.timeline_rounded,
                color: const Color(0xFF6366F1),
                onTap: () => AppDialogEngine.showTimeline(
                  context,
                  steps: const [
                    AppTimelineStep('Tạo lệnh', description: 'Đã ghi nhận yêu cầu'),
                    AppTimelineStep('Xác thực', description: 'Kiểm tra OTP / sinh trắc'),
                    AppTimelineStep('Ngân hàng xử lý', description: 'Chuyển tới Vietcombank'),
                    AppTimelineStep('Hoàn tất'),
                  ],
                  events: _demoTimeline(fail: false),
                ),
              ),
              _DemoCard(
                label: 'Timeline lỗi',
                icon: Icons.running_with_errors_rounded,
                color: const Color(0xFFDC2626),
                onTap: () => AppDialogEngine.showTimeline(
                  context,
                  steps: const [
                    AppTimelineStep('Tạo lệnh'),
                    AppTimelineStep('Xác thực'),
                    AppTimelineStep('Ngân hàng xử lý'),
                    AppTimelineStep('Hoàn tất'),
                  ],
                  events: _demoTimeline(fail: true),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Đánh giá',
                icon: Icons.sentiment_satisfied_alt_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () async {
                  final stars = await AppDialogEngine.showRating(
                    context,
                    onSubmit: (r, tags, comment) => Future.delayed(
                      const Duration(milliseconds: 700),
                      () => debugPrint('⭐ $r $tags $comment'),
                    ),
                  );
                  debugPrint('Rating: $stars');
                },
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Người nhận',
                icon: Icons.contacts_rounded,
                color: const Color(0xFF2563EB),
                onTap: () async {
                  final r = await AppDialogEngine.showRecipientPicker(
                    context,
                    recipients: _demoRecipients,
                    recent: _demoRecipients.take(4).toList(),
                  );
                  debugPrint('Recipient: ${r?.name}');
                },
              ),
              _DemoCard(
                label: 'Chia hoá đơn',
                icon: Icons.call_split_rounded,
                color: const Color(0xFF10B981),
                onTap: () async {
                  final shares = await AppDialogEngine.showBillSplit(
                    context,
                    total: 1250000,
                    people: const ['Bạn', 'Trần An', 'Lê Bình', 'Phạm Chi'],
                  );
                  debugPrint('Split: $shares');
                },
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Hết phiên 15s',
                icon: Icons.hourglass_bottom_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () async {
                  final a = await AppDialogEngine.showSessionTimeout(
                    context,
                    countdown: const Duration(seconds: 15),
                    onStay: () => Future.delayed(
                        const Duration(milliseconds: 800), () => true),
                  );
                  debugPrint('Session: $a');
                },
              ),
              _DemoCard(
                label: 'Đăng nhập lạ',
                icon: Icons.gpp_maybe_rounded,
                color: const Color(0xFFDC2626),
                onTap: () async {
                  final isMe = await AppDialogEngine.showSecurityAlert(
                    context,
                    device: 'iPhone 15 Pro • iOS 26.1',
                    location: 'Quận 1, TP. Hồ Chí Minh',
                    time: DateTime.now(),
                    ip: '113.161.42.7',
                  );
                  debugPrint('Security: $isMe');
                },
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Giới thiệu',
                icon: Icons.auto_awesome_rounded,
                color: const Color(0xFF8B5CF6),
                onTap: () => AppDialogEngine.showOnboarding(
                  context,
                  pages: const [
                    AppOnboardingPage(
                      title: 'Chuyển tiền 24/7',
                      description: 'Chuyển nhanh tới mọi ngân hàng, miễn phí, chỉ vài giây.',
                      icon: Icons.send_rounded,
                      color: Color(0xFF2563EB),
                    ),
                    AppOnboardingPage(
                      title: 'Quét QR thanh toán',
                      description: 'Thanh toán tại hàng nghìn cửa hàng bằng một lần quét.',
                      icon: Icons.qr_code_scanner_rounded,
                      color: Color(0xFF10B981),
                    ),
                    AppOnboardingPage(
                      title: 'Bảo mật sinh trắc học',
                      description: 'Face ID / vân tay bảo vệ mọi giao dịch của bạn.',
                      icon: Icons.fingerprint_rounded,
                      color: Color(0xFF8B5CF6),
                    ),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Tiết kiệm',
                icon: Icons.savings_rounded,
                color: const Color(0xFF0EA5E9),
                onTap: () async {
                  final added = await AppDialogEngine.showSavingsGoal(
                    context,
                    goalName: 'Du lịch Nhật Bản',
                    target: 2000000,
                    saved: 1350000,
                    icon: Icons.flight_takeoff_rounded,
                  );
                  debugPrint('Deposited: $added');
                },
              ),
              _DemoCard(
                label: 'Chi tiêu',
                icon: Icons.insights_rounded,
                color: const Color(0xFF6366F1),
                onTap: () => AppDialogEngine.showSpendingInsight(
                  context,
                  periodLabel: 'Tháng 12/2026',
                  categories: const [
                    AppSpendingCategory(name: 'Ăn uống', amount: 4200000, previous: 3600000, icon: Icons.restaurant_rounded, color: Color(0xFFF97316)),
                    AppSpendingCategory(name: 'Mua sắm', amount: 2800000, previous: 3500000, icon: Icons.shopping_bag_rounded, color: Color(0xFFEC4899)),
                    AppSpendingCategory(name: 'Di chuyển', amount: 1150000, previous: 1200000, icon: Icons.directions_car_rounded, color: Color(0xFF0EA5E9)),
                    AppSpendingCategory(name: 'Hoá đơn', amount: 1900000, previous: 1850000, icon: Icons.receipt_rounded, color: Color(0xFF10B981)),
                    AppSpendingCategory(name: 'Giải trí', amount: 650000, previous: 300000, icon: Icons.movie_rounded, color: Color(0xFF8B5CF6)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Khoảng ngày',
                icon: Icons.date_range_rounded,
                color: const Color(0xFF14B8A6),
                onTap: () async {
                  final r = await AppDialogEngine.showDateRange(context);
                  debugPrint('Range: ${r?.start} → ${r?.end}');
                },
              ),
              _DemoCard(
                label: 'Quản lý thẻ',
                icon: Icons.credit_card_rounded,
                color: const Color(0xFF7C3AED),
                onTap: () async {
                  final s = await AppDialogEngine.showCardControls(
                    context,
                    card: const AppCardInfo(
                      holder: 'Nguyen Van A',
                      number: '4111 2222 3333 4444',
                      expiry: '08/29',
                      cvv: '123',
                    ),
                    limit: 15000000,
                    spentThisMonth: 9800000,
                    authenticate: () async =>
                        await AppDialogEngine.showBiometric(
                          context,
                          authenticate: () => Future.delayed(
                              const Duration(milliseconds: 1200), () => true),
                        ) ==
                        AppBiometricResult.success,
                  );
                  debugPrint('Card: frozen=${s?.frozen} limit=${s?.limit}');
                },
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Tính khoản vay',
                icon: Icons.calculate_rounded,
                color: const Color(0xFF2563EB),
                onTap: () async {
                  final q = await AppDialogEngine.showLoanCalculator(context);
                  debugPrint('Loan: ${q?.amount} / ${q?.months}m → ${q?.monthlyPayment}');
                },
              ),
              _DemoCard(
                label: 'Ngoại tệ',
                icon: Icons.currency_exchange_rounded,
                color: const Color(0xFF0F766E),
                onTap: () => AppDialogEngine.showExchange(
                  context,
                  currencies: _demoCurrencies,
                  rates: _demoRateStream(),
                  history: const {
                    'USD': [25310, 25360, 25340, 25390, 25420, 25405, 25430],
                    'EUR': [27620, 27580, 27650, 27700, 27680, 27720, 27750],
                    'JPY': [168, 167.5, 167.8, 166.9, 167.2, 166.8, 166.5],
                    'SGD': [19020, 19050, 19040, 19080, 19100, 19090, 19120],
                  },
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _DemoRow(children: [
              _DemoCard(
                label: 'Thẻ cào',
                icon: Icons.style_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () => AppDialogEngine.showScratchCard(
                  context,
                  prizeText: 'Voucher 50.000 ₫',
                ),
              ),
              _DemoCard(
                label: 'Vòng quay',
                icon: Icons.casino_rounded,
                color: const Color(0xFFDC2626),
                onTap: () async {
                  final won = await AppDialogEngine.showLuckyWheel(
                    context,
                    segments: _demoWheel,
                    // Demo: giả lập server trả kết quả sau 600ms.
                    pickWinner: () => Future.delayed(
                      const Duration(milliseconds: 600),
                      () => math.Random().nextInt(_demoWheel.length),
                    ),
                  );
                  debugPrint('Wheel: ${won == null ? null : _demoWheel[won].label}');
                },
              ),
            ]),

            const SizedBox(height: 28),

            // ── DIALOGS ADVANCED ────────────────────────
            _SectionTitle(title: '⚙️ Dialog – Nâng cao', subtitle: 'Custom config'),
            const SizedBox(height: 12),

            _ListTile(
              label: 'Info – 2 nút (Confirm + Cancel)',
              color: const Color(0xFF3B82F6),
              onTap: () => AppDialogEngine.showInfo(
                context,
                title: 'Cập nhật ứng dụng',
                message: 'Phiên bản 2.1.0 đã sẵn sàng. Cập nhật ngay để trải nghiệm tính năng mới nhất?',
                showCancelButton: true,
                confirmText: 'Cập nhật ngay',
                cancelText: 'Để sau',
                onConfirm: () => debugPrint('🚀 Bắt đầu cập nhật'),
              ),
            ),
            _ListTile(
              label: 'Error – Không thể đóng bằng tap ngoài',
              color: const Color(0xFFEF4444),
              onTap: () => AppDialogEngine.showError(
                context,
                title: 'Lỗi xác thực',
                message: 'Token của bạn đã hết hạn. Vui lòng đăng nhập lại để tiếp tục sử dụng.',
                barrierDismissible: false,
                confirmText: 'Đăng nhập lại',
                onConfirm: () => debugPrint('🔑 Redirect to Login'),
              ),
            ),
            _ListTile(
              label: 'Highlight – Làm nổi bật từ khóa trong nội dung',
              color: const Color(0xFF0EA5E9),
              onTap: () => AppDialogEngine.showHighlightMessage(
                context,
                title: 'Xóa tài khoản',
                message: 'Hành động này sẽ xóa vĩnh viễn tài khoản của bạn. Mọi dữ liệu không thể khôi phục.',
                highlights: {
                  'xóa vĩnh viễn': const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                  'không thể khôi phục': const TextStyle(fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                },
                showCancelButton: true,
                confirmText: 'Đã hiểu và xóa',
                cancelText: 'Hủy bỏ',
              ),
            ),
            _ListTile(
              label: 'Success – Custom widget content',
              color: const Color(0xFF22C55E),
              onTap: () => AppDialogEngine.show(
                context,
                config: AppDialogConfig(
                  title: 'Tải lên hoàn tất!',
                  message: '',
                  type: AppDialogType.success,
                  confirmText: 'Xem kết quả',
                  contentWidget: Column(
                    children: [
                      const Text(
                        '3 tệp đã được tải lên thành công',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.3)),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _StatItem(label: 'Tệp', value: '3'),
                            _StatItem(label: 'Kích thước', value: '12.4 MB'),
                            _StatItem(label: 'Thời gian', value: '2.3s'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _ListTile(
              label: 'Warning – Custom icon',
              color: const Color(0xFFF59E0B),
              onTap: () => AppDialogEngine.show(
                context,
                config: AppDialogConfig(
                  title: 'Pin sắp hết',
                  message: 'Thiết bị của bạn chỉ còn 8% pin. Vui lòng sạc để tránh gián đoạn.',
                  type: AppDialogType.warning,
                  confirmText: 'Tôi biết rồi',
                  customIcon: const Icon(Icons.battery_alert_rounded, color: Color(0xFFF59E0B), size: 32),
                ),
              ),
            ),
            _ListTile(
              label: '⚙️ Process Stepper – Quy trình nhiều bước động (Config-driven)',
              color: const Color(0xFF7C3AED),
              onTap: () {
                AppDialogEngine.showStepper(
                  context,
                  title: 'Đang triển khai dịch vụ Cloud',
                  steps: [
                    AppProcessStepConfig(
                      title: 'Khởi tạo cụm Server Kubernetes',
                      processingSubtitle: 'Đang khởi tạo cụm server...',
                      action: () async {
                        await Future.delayed(const Duration(seconds: 2));
                        return {'clusterId': 'K8S-CLUSTER-V9', 'nodeCount': 3};
                      },
                      subtitleBuilder: (result) => 'Đã kích hoạt cụm ${result['clusterId']} (${result['nodeCount']} Node)',
                    ),
                    AppProcessStepConfig(
                      title: 'Cấu hình CDN & SSL Certificates',
                      processingSubtitle: 'Đang thiết lập cổng bảo mật SSL...',
                      action: () async {
                        await Future.delayed(const Duration(seconds: 2));
                        // Thi thoảng giả lập lỗi để test tính năng Retry cho trực quan
                        return {'domain': 'app.coupon.internal', 'ssl': 'Let\'s Encrypt Wildcard'};
                      },
                      subtitleBuilder: (result) => 'Đã cấu hình ${result['domain']} qua ${result['ssl']}',
                    ),
                    AppProcessStepConfig(
                      title: 'Đồng bộ cơ sở dữ liệu phân tán',
                      processingSubtitle: 'Đang đồng bộ dữ liệu...',
                      action: () async {
                        await Future.delayed(const Duration(seconds: 2));
                        return {'records': 12540, 'duration': '1.2s'};
                      },
                      subtitleBuilder: (result) => 'Đã đồng bộ ${result['records']} bản ghi trong ${result['duration']}',
                    ),
                  ],
                  summaryTitleBuilder: (results) {
                    return '🚀 Dịch vụ của bạn đã được deploy hoàn tất!';
                  },
                  summaryNotesBuilder: (results) {
                    final k8s = results[0];
                    final cdn = results[1];
                    final db = results[2];
                    return [
                      if (k8s != null) 'Cụm Kubernetes: ${k8s['clusterId']}',
                      if (cdn != null) 'Domain liên kết: ${cdn['domain']}',
                      if (db != null) 'Đồng bộ dữ liệu: ${db['records']} bản ghi',
                    ];
                  },
                );
              },
            ),
            _ListTile(
              label: '📥 Multi-file Download – Tải xuống đồng thời nhiều tệp (Giả lập Lỗi & Retry)',
              color: const Color(0xFF3B82F6),
              onTap: () {
                int dbTryCount = 0;
                AppDialogEngine.showMultiDownload(
                  context,
                  title: 'Tải xuống gói tài nguyên cập nhật',
                  files: [
                    AppTransferFileConfig(
                      name: 'Hình ảnh assets & icons hệ thống.zip',
                      sizeInMB: 12.4,
                      transferAction: (onProgress) async {
                        double current = 0.0;
                        while (current < 1.0) {
                          await Future.delayed(const Duration(milliseconds: 100));
                          current += 0.1;
                          onProgress(current);
                        }
                      },
                    ),
                    AppTransferFileConfig(
                      name: 'Cơ sở dữ liệu SQLite offline_v2.db',
                      sizeInMB: 4.8,
                      transferAction: (onProgress) async {
                        dbTryCount++;
                        double current = 0.0;
                        while (current < 1.0) {
                          await Future.delayed(const Duration(milliseconds: 80));
                          current += 0.15;
                          onProgress(current.clamp(0.0, 1.0));
                          
                          // Lần đầu tiên: Đang tải đến 60% thì đứt mạng (ném lỗi)
                          if (dbTryCount == 1 && current >= 0.6) {
                            throw Exception("Mất kết nối server giữa chừng!");
                          }
                        }
                      },
                    ),
                    AppTransferFileConfig(
                      name: 'Tài liệu hướng dẫn sử dụng PDF.pdf',
                      sizeInMB: 28.1,
                      transferAction: (onProgress) async {
                        double current = 0.0;
                        while (current < 1.0) {
                          await Future.delayed(const Duration(milliseconds: 150));
                          current += 0.08;
                          onProgress(current);
                        }
                      },
                    ),
                  ],
                  onCompleted: () => debugPrint('📥 Tải xuống tất cả tệp thành công!'),
                  onCanceled: () => debugPrint('❌ Người dùng đã hủy tải xuống!'),
                );
              },
            ),
            _ListTile(
              label: '📤 Multi-file Upload – Tải lên đồng thời nhiều tệp',
              color: const Color(0xFF8B5CF6),
              onTap: () {
                AppDialogEngine.showMultiUpload(
                  context,
                  title: 'Tải lên tài liệu phê duyệt',
                  files: [
                    AppTransferFileConfig(
                      name: 'Báo cáo tài chính quý 1_2026.xlsx',
                      sizeInMB: 3.5,
                      transferAction: (onProgress) async {
                        double current = 0.0;
                        while (current < 1.0) {
                          await Future.delayed(const Duration(milliseconds: 120));
                          current += 0.12;
                          onProgress(current);
                        }
                      },
                    ),
                    AppTransferFileConfig(
                      name: 'Hợp đồng lao động mẫu.docx',
                      sizeInMB: 1.2,
                      transferAction: (onProgress) async {
                        double current = 0.0;
                        while (current < 1.0) {
                          await Future.delayed(const Duration(milliseconds: 60));
                          current += 0.2;
                          onProgress(current);
                        }
                      },
                    ),
                    AppTransferFileConfig(
                      name: 'Video nghiệm thu công trình.mp4',
                      sizeInMB: 84.6,
                      transferAction: (onProgress) async {
                        double current = 0.0;
                        while (current < 1.0) {
                          await Future.delayed(const Duration(milliseconds: 200));
                          current += 0.05;
                          onProgress(current);
                        }
                      },
                    ),
                  ],
                  onCompleted: () => debugPrint('📤 Tải lên tất cả tệp thành công!'),
                  onCanceled: () => debugPrint('❌ Người dùng đã hủy tải lên!'),
                );
              },
            ),

            const SizedBox(height: 28),

            // ── UPDATE PATCH DIALOG ──────────────────────
            _SectionTitle(
              title: '🚀 Update Patch Dialog',
              subtitle: 'AppDialogEngine.showUpdatePatch — Hot patch / Code push',
            ),
            const SizedBox(height: 12),

            _DemoRow(children: [
              _DemoCard(
                label: 'Default',
                icon: Icons.system_update_rounded,
                color: const Color(0xFF2575FC),
                onTap: () => AppDialogEngine.showUpdatePatch(
                  version: '1.2.3',
                  changelog: const [
                    'Sửa lỗi crash khi mở camera trên Android 14.',
                    'Cải thiện tốc độ tải danh sách phiếu thi công.',
                    'Tinh chỉnh nhỏ về typography & spacing.',
                  ],
                  onUpdate: () => debugPrint('▶️ User bấm Cập nhật (chưa simulate)'),
                ),
              ),
              _DemoCard(
                label: 'Auto sim',
                icon: Icons.play_circle_fill_rounded,
                color: const Color(0xFF16A34A),
                onTap: () => AppDialogEngine.showUpdatePatch(
                  version: '2.0.0',
                  changelog: const [
                    'Đại tu giao diện theo design system mới.',
                    'Hỗ trợ Dark mode toàn bộ ứng dụng.',
                    'Tích hợp Shorebird code push hoàn chỉnh.',
                  ],
                  isDownloading: true,
                  autoSimulate: true,
                  onUpdate: () {},
                ),
              ),
              _DemoCard(
                label: 'Manual sim',
                icon: Icons.touch_app_rounded,
                color: const Color(0xFFEA580C),
                onTap: () => AppDialogEngine.showUpdatePatch(
                  version: '1.5.0-beta',
                  changelog: const [
                    'Thêm tab "Quà tặng" trong menu chính.',
                    'Tối ưu memory khi xem ảnh dung lượng lớn.',
                  ],
                  showSimulator: true,
                  onUpdate: () => debugPrint('▶️ Bắt đầu mô phỏng tải...'),
                ),
              ),
              _DemoCard(
                label: 'Long log',
                icon: Icons.description_rounded,
                color: const Color(0xFF7C3AED),
                onTap: () => AppDialogEngine.showUpdatePatch(
                  version: '3.0.0',
                  changelog: List.generate(
                    15,
                    (i) =>
                        'Thay đổi #${i + 1}: tối ưu hiệu năng module ${String.fromCharCode(65 + i)}.',
                  ),
                  onUpdate: () {},
                ),
              ),
            ]),

            const SizedBox(height: 16),

            _DemoRow(children: [
              _DemoCard(
                label: 'Progress 30%',
                icon: Icons.donut_small_rounded,
                color: const Color(0xFF0EA5E9),
                onTap: () => AppDialogEngine.showUpdatePatch(
                  version: '1.4.0',
                  changelog: const [
                    'Đang tiếp tục bản tải dở trước đó.',
                    'Khôi phục checkpoint từ phiên trước.',
                  ],
                  progress: 0.3,
                  isDownloading: true,
                  autoSimulate: true,
                  onUpdate: () {},
                ),
              ),
              _DemoCard(
                label: 'Patch tối thiểu',
                icon: Icons.bug_report_rounded,
                color: const Color(0xFFDC2626),
                onTap: () => AppDialogEngine.showUpdatePatch(
                  version: '1.2.4-hotfix',
                  changelog: const [
                    'Hotfix lỗi đăng nhập trên iOS 18.',
                  ],
                  onUpdate: () {},
                ),
              ),
              const SizedBox.shrink(),
              const SizedBox.shrink(),
            ]),

            const SizedBox(height: 28),

            // ── SNACKBARS ────────────────────────────────
            _SectionTitle(title: '🍞 Snackbars – Bottom', subtitle: 'AppSnackbarEngine'),
            const SizedBox(height: 12),

            _DemoRow(children: [
              _DemoCard(
                label: 'Info',
                icon: Icons.info_rounded,
                color: const Color(0xFF1E40AF),
                onTap: () => AppSnackbarEngine.showInfo(
                  context,
                  message: 'Email xác nhận đã được gửi tới hộp thư của bạn.',
                ),
              ),
              _DemoCard(
                label: 'Error',
                icon: Icons.error_rounded,
                color: const Color(0xFFB91C1C),
                onTap: () => AppSnackbarEngine.showError(
                  context,
                  message: 'Tải dữ liệu thất bại. Vui lòng thử lại.',
                ),
              ),
              _DemoCard(
                label: 'Success',
                icon: Icons.check_circle_rounded,
                color: const Color(0xFF15803D),
                onTap: () => AppSnackbarEngine.showSuccess(
                  context,
                  message: 'Cài đặt đã được lưu thành công!',
                ),
              ),
              _DemoCard(
                label: 'Warning',
                icon: Icons.warning_rounded,
                color: const Color(0xFFB45309),
                onTap: () => AppSnackbarEngine.showWarning(
                  context,
                  message: 'Kết nối không ổn định. Một số tính năng có thể bị hạn chế.',
                ),
              ),
            ]),

            const SizedBox(height: 20),

            _SectionTitle(
              title: '🍞 Snackbars – Top',
              subtitle: 'TopOverlayBanner · Overlay · Queue · Slide-from-top',
            ),
            const SizedBox(height: 8),

            // Info chip – giải thích cơ chế
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF3B82F6)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RichText(
                      text: const TextSpan(
                        style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF), height: 1.5),
                        children: [
                          TextSpan(text: 'Dùng lại ', style: TextStyle(fontWeight: FontWeight.w400)),
                          TextSpan(text: 'TopOverlayBanner', style: TextStyle(fontWeight: FontWeight.w700)),
                          TextSpan(text: ' – Overlay engine với cơ chế ', style: TextStyle(fontWeight: FontWeight.w400)),
                          TextSpan(text: 'Queue', style: TextStyle(fontWeight: FontWeight.w700)),
                          TextSpan(
                            text: ': nhiều banner gọi liên tiếp sẽ xếp hàng, không đè nhau.',
                            style: TextStyle(fontWeight: FontWeight.w400),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            _DemoRow(children: [
              _DemoCard(
                label: 'Info ↑',
                icon: Icons.info_rounded,
                color: const Color(0xFF1E40AF),
                onTap: () => AppSnackbarEngine.showInfo(
                  context,
                  message: 'Bạn có tin nhắn mới từ hỗ trợ khách hàng.',
                  position: AppSnackbarPosition.top,
                ),
              ),
              _DemoCard(
                label: 'Error ↑',
                icon: Icons.error_rounded,
                color: const Color(0xFFB91C1C),
                onTap: () => AppSnackbarEngine.showError(
                  context,
                  message: 'Phiên đăng nhập hết hạn!',
                  position: AppSnackbarPosition.top,
                ),
              ),
              _DemoCard(
                label: 'Success ↑',
                icon: Icons.check_circle_rounded,
                color: const Color(0xFF15803D),
                onTap: () => AppSnackbarEngine.showSuccess(
                  context,
                  message: 'Hình ảnh đã được tải lên!',
                  position: AppSnackbarPosition.top,
                ),
              ),
              _DemoCard(
                label: 'Warning ↑',
                icon: Icons.warning_rounded,
                color: const Color(0xFFB45309),
                onTap: () => AppSnackbarEngine.showWarning(
                  context,
                  message: 'Bộ nhớ gần đầy (90%).',
                  position: AppSnackbarPosition.top,
                ),
              ),
            ]),

            const SizedBox(height: 12),

            // Queue demo
            _ListTile(
              label: '🧪 Test Queue – Spam 3 banners liên tiếp',
              color: const Color(0xFF7C3AED),
              onTap: () {
                AppSnackbarEngine.showInfo(
                  context,
                  message: '[1/3] Thao tác thứ nhất hoàn thành.',
                  position: AppSnackbarPosition.top,
                  duration: const Duration(seconds: 2),
                );
                AppSnackbarEngine.showSuccess(
                  context,
                  message: '[2/3] Dữ liệu đã được đồng bộ lên server.',
                  position: AppSnackbarPosition.top,
                  duration: const Duration(seconds: 2),
                );
                AppSnackbarEngine.showWarning(
                  context,
                  message: '[3/3] Một số mục chưa được đồng bộ.',
                  position: AppSnackbarPosition.top,
                  duration: const Duration(seconds: 2),
                );
              },
            ),
            _ListTile(
              label: '🗑 Clear Queue (xoá toàn bộ hàng đợi)',
              color: const Color(0xFFEF4444),
              onTap: () => AppSnackbarEngine.clearTopQueue(),
            ),

            const SizedBox(height: 20),

            _SectionTitle(title: '⚡ Snackbar – Action Button', subtitle: 'actionLabel + onAction'),
            const SizedBox(height: 12),

            _ListTile(
              label: 'Success + Hoàn tác',
              color: const Color(0xFF15803D),
              onTap: () => AppSnackbarEngine.showSuccess(
                context,
                message: 'Tin nhắn đã được xoá.',
                actionLabel: 'Hoàn tác',
                onAction: () => debugPrint('↩️ Đã hoàn tác xoá'),
              ),
            ),
            _ListTile(
              label: 'Error + Thử lại',
              color: const Color(0xFFB91C1C),
              onTap: () => AppSnackbarEngine.showError(
                context,
                message: 'Gửi ảnh thất bại. Kiểm tra kết nối.',
                actionLabel: 'Thử lại',
                duration: const Duration(seconds: 6),
                onAction: () => debugPrint('🔄 Đang thử lại...'),
              ),
            ),
            _ListTile(
              label: 'Info + Xem chi tiết',
              color: const Color(0xFF1E40AF),
              onTap: () => AppSnackbarEngine.showInfo(
                context,
                message: 'Đã có cập nhật mới cho ứng dụng.',
                actionLabel: 'Xem',
                onAction: () => debugPrint('🔗 Mở cửa hàng'),
              ),
            ),

            const SizedBox(height: 20),

            _SectionTitle(title: '⭐ Snackbars – Advanced Actions', subtitle: 'Interactive & Custom Actions'),
            const SizedBox(height: 12),

            _ListTile(
              label: '👥 Multi-Action: Kết bạn (Đồng ý / Bỏ qua)',
              color: const Color(0xFF8B5CF6),
              onTap: () {
                AppSnackbarEngine.showInfo(
                  context,
                  message: 'Nguyễn Văn A gửi yêu cầu kết bạn.',
                  position: AppSnackbarPosition.bottom,
                  duration: const Duration(seconds: 8),
                  actionLabel: 'Đồng ý',
                  onAction: () => debugPrint('Accept Friend Request'),
                  additionalActions: [
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        debugPrint('Ignore Request');
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Text(
                          'Bỏ qua',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            _ListTile(
              label: '⏳ Background Task: Tiến trình upload (Custom Widget & Leading)',
              color: const Color(0xFF0D9488),
              onTap: () {
                AppSnackbarEngine.showSuccess(
                  context,
                  message: '',
                  position: AppSnackbarPosition.bottom,
                  duration: const Duration(seconds: 5),
                  leading: const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  contentWidget: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Đang tải lên báo cáo doanh thu...',
                        style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: const LinearProgressIndicator(
                          value: 0.65,
                          minHeight: 4,
                          backgroundColor: Colors.white24,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            _ListTile(
              label: '🔥 Top Banner (Hold to Pause & Swipe to Close)',
              color: const Color(0xFFEF4444),
              onTap: () {
                AppSnackbarEngine.showWarning(
                  context,
                  message: 'Chú ý: Vuốt LÊN để tắt nhanh banner. Nhấn GIỮ để dừng đếm ngược.',
                  position: AppSnackbarPosition.top,
                  duration: const Duration(seconds: 4),
                );
              },
            ),

            const SizedBox(height: 20),

            _SectionTitle(title: '💬 Bottom Sheets – Trượt đáy màn hình', subtitle: 'AppBottomSheetEngine'),
            const SizedBox(height: 12),

            _ListTile(
              label: '🚪 Confirmation: Xác nhận Đăng xuất (Warning)',
              color: const Color(0xFFEA580C),
              onTap: () {
                AppBottomSheetEngine.showWarning(
                  context,
                  title: 'Xác nhận Đăng xuất',
                  subtitle: 'Bạn có chắc chắn muốn đăng xuất khỏi hệ thống? Mọi phiên làm việc trên các thiết bị khác sẽ vẫn được duy trì.',
                  confirmText: 'Đăng xuất ngay',
                  cancelText: 'Huỷ bỏ',
                  onConfirm: () => debugPrint('🚪 User logged out'),
                );
              },
            ),

            _ListTile(
              label: '🎉 Confirmation: Thanh toán thành công (Success)',
              color: const Color(0xFF16A34A),
              onTap: () {
                AppBottomSheetEngine.showSuccess(
                  context,
                  title: 'Nạp tiền thành công!',
                  subtitle: 'Tài khoản của bạn đã được cộng 200,000đ. Hệ thống sẽ cập nhật số dư khả dụng ngay lập tức.',
                  confirmText: 'Xem số dư',
                  cancelText: 'Đóng lại',
                  onConfirm: () => debugPrint('💰 View balance'),
                );
              },
            ),

            _ListTile(
              label: '📂 Action Menu Sheet: Quản lý tài liệu (4 Options)',
              color: const Color(0xFF2563EB),
              onTap: () {
                AppBottomSheetEngine.showActionSheet(
                  context,
                  title: 'Quản lý tài liệu',
                  subtitle: 'Chọn tác vụ muốn áp dụng cho file "Báo cáo tài chính Q4.pdf":',
                  actions: [
                    AppBottomSheetActionItem(
                      label: 'Chia sẻ qua Email / Telegram',
                      icon: Icons.share_rounded,
                      onTap: () => debugPrint('🔗 Shared document'),
                    ),
                    AppBottomSheetActionItem(
                      label: 'Đổi tên tài liệu',
                      icon: Icons.edit_rounded,
                      onTap: () => debugPrint('📝 Renamed document'),
                    ),
                    AppBottomSheetActionItem(
                      label: 'Tải về thiết bị offline',
                      icon: Icons.download_rounded,
                      onTap: () => debugPrint('📥 Downloaded document'),
                    ),
                    AppBottomSheetActionItem(
                      label: 'Xoá vĩnh viễn tệp tin',
                      icon: Icons.delete_forever_rounded,
                      isDestructive: true,
                      onTap: () => debugPrint('🚨 Deleted permanently'),
                    ),
                  ],
                );
              },
            ),

            _ListTile(
              label: '⏳ Custom Sheet: Nhập mã xác thực OTP',
              color: const Color(0xFF7C3AED),
              onTap: () {
                final otpController = TextEditingController();
                AppBottomSheetEngine.showCustom(
                  context,
                  title: 'Xác thực OTP giao dịch',
                  confirmText: 'Xác nhận OTP',
                  cancelText: 'Gửi lại mã',
                  onConfirm: () => debugPrint('🔑 Verified OTP: ${otpController.text}'),
                  onCancel: () => debugPrint('🔄 Resend OTP requested'),
                  contentWidget: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Vui lòng nhập mã bảo mật 6 số đã được gửi qua SMS đến số điện thoại đăng ký của bạn.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF6B7280), height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: otpController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 8),
                        decoration: InputDecoration(
                          hintText: '000000',
                          hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            _ListTile(
              label: '↕️ Drag nhiều nấc: Danh sách dài (40% / 70% / 95%)',
              color: const Color(0xFF0891B2),
              onTap: () {
                AppBottomSheetEngine.showActionSheet(
                  context,
                  title: 'Chọn chi nhánh',
                  subtitle: 'Kéo lên để xem thêm, kéo xuống dưới 25% để đóng.',
                  drag: const AppBottomSheetDragConfig(
                    initialSize: 0.4,
                    snapSizes: [0.4, 0.7],
                  ),
                  actions: [
                    for (var i = 1; i <= 30; i++)
                      AppBottomSheetActionItem(
                        label: 'Chi nhánh số $i',
                        icon: Icons.store_rounded,
                        onTap: () => debugPrint('🏬 Picked branch $i'),
                      ),
                  ],
                );
              },
            ),

            _ListTile(
              label: '↕️ Drag tự do: Nội dung tuỳ biến, không hít nấc, không đóng khi kéo',
              color: const Color(0xFF0D9488),
              onTap: () {
                AppBottomSheetEngine.showCustom(
                  context,
                  title: 'Điều khoản sử dụng',
                  confirmText: 'Đồng ý',
                  drag: const AppBottomSheetDragConfig(
                    initialSize: 0.6,
                    minSize: 0.3,
                    snap: false,
                    closeOnMinSize: false,
                  ),
                  contentWidget: Text(
                    List.filled(
                      12,
                      'Nội dung điều khoản mẫu để thử cuộn bên trong sheet khi kéo giãn chiều cao. ',
                    ).join(),
                    style: const TextStyle(fontSize: 14, height: 1.5),
                  ),
                );
              },
            ),

            const SizedBox(height: 40),

            _SectionTitle(title: '🔘 Selector Widget', subtitle: 'ShowSelector & LoadMoreSelector'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ShowSelector<OptionModel>(
                title: 'Chọn phòng ban',
                hint: 'Tìm kiếm phòng ban...',
                selectedItems: const [],
                selectedLength: 1, // Single select
                showSelectedConfirm: true,
                onChanged: (values) {
                  debugPrint('Selected: $values');
                },
                getListFunction: (pageSize, pageNumber, keyword) async {
                  await Future.delayed(const Duration(seconds: 1)); // Mock network delay
                  
                  final mockData = List.generate(
                    pageSize,
                    (i) {
                      final id = (pageNumber - 1) * pageSize + i + 1;
                      return OptionModel(id: id, name: 'Phòng ban số $id ${keyword.isNotEmpty ? '($keyword)' : ''}');
                    },
                  );
                  
                  final model = LoadMoreModel<OptionModel>.init(mockData);
                  model.total = 50; // Mock total records
                  return model;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════
// Helper Widgets
// ════════════════════════════════════════════

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111827),
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: Color(0xFF9CA3AF),
          ),
        ),
      ],
    );
  }
}

class _DemoRow extends StatelessWidget {
  const _DemoRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: children
          .map((child) => Expanded(child: child))
          .toList(),
    );
  }
}

class _DemoCard extends StatelessWidget {
  const _DemoCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListTile extends StatelessWidget {
  const _ListTile({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF374151),
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF16A34A),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }
}

/// Demo luồng thanh toán: trượt xác nhận → Face ID (fallback OTP) → pending → kết quả → thưởng.
Future<void> _runPaymentFlow(BuildContext context) async {
  const amount = 1250000;
  const details = [
    ('Người nhận', 'NGUYEN VAN A'),
    ('Ngân hàng', 'Vietcombank • 0123 4567 89'),
  ];
  final confirmed = await AppDialogEngine.showSwipeConfirm(
    context,
    amount: amount,
    details: details,
  );
  if (!confirmed || !context.mounted) return;

  final bio = await AppDialogEngine.showBiometric(
    context,
    authenticate: () =>
        Future.delayed(const Duration(milliseconds: 1500), () => true),
  );
  if (!context.mounted) return;
  if (bio == AppBiometricResult.cancelled) return;
  if (bio == AppBiometricResult.fallback) {
    final otpOk = await AppDialogEngine.showOtp(
      context,
      obscure: true,
      title: 'Nhập mã PIN',
      subtitle: 'Demo: 123456',
      onVerify: (code) => Future.delayed(
          const Duration(milliseconds: 600), () => code == '123456'),
    );
    if (!otpOk || !context.mounted) return;
  }

  await AppDialogEngine.showTransactionPending(
    context,
    amount: amount,
    details: details,
    transactionId: 'FT26350899999',
    shareReceiptImage: true,
    result: Future.delayed(
      const Duration(seconds: 2),
      () => const AppTransactionResult.success(),
    ),
  );
  if (!context.mounted) return;
  await AppDialogEngine.showReward(context, amount: 12500);
}

/// Demo: giả lập server đẩy trạng thái từng bước mỗi ~1.2s.
Stream<AppTimelineEvent> _demoTimeline({required bool fail}) async* {
  const tick = Duration(milliseconds: 1200);
  yield const AppTimelineEvent(0, AppTimelineStepStatus.active);
  await Future.delayed(tick);
  yield const AppTimelineEvent(0, AppTimelineStepStatus.done, note: 'Mã lệnh: FT26350899999');
  yield const AppTimelineEvent(1, AppTimelineStepStatus.active);
  await Future.delayed(tick);
  yield const AppTimelineEvent(1, AppTimelineStepStatus.done);
  yield const AppTimelineEvent(2, AppTimelineStepStatus.active, note: 'Đang chờ ngân hàng phản hồi...');
  await Future.delayed(tick * 2);
  if (fail) {
    yield const AppTimelineEvent(2, AppTimelineStepStatus.failed,
        note: 'Ngân hàng thụ hưởng từ chối. Tiền chưa bị trừ.');
    return;
  }
  yield const AppTimelineEvent(2, AppTimelineStepStatus.done, note: 'Ngân hàng đã chấp nhận');
  yield const AppTimelineEvent(3, AppTimelineStepStatus.active);
  await Future.delayed(tick);
  yield const AppTimelineEvent(3, AppTimelineStepStatus.done);
}

const _demoRecipients = [
  AppRecipient(name: 'Nguyễn Văn An', accountNumber: '0123456789', bankName: 'VCB', isFavorite: true),
  AppRecipient(name: 'Trần Thị Bình', accountNumber: '1903221188', bankName: 'TCB'),
  AppRecipient(name: 'Lê Hoàng Cường', accountNumber: '0071000123', bankName: 'VCB'),
  AppRecipient(name: 'Phạm Minh Đức', accountNumber: '2223334445', bankName: 'MB', isFavorite: true),
  AppRecipient(name: 'Võ Thu Hà', accountNumber: '8801234567', bankName: 'ACB'),
  AppRecipient(name: 'Đặng Quốc Khánh', accountNumber: '5550001112', bankName: 'BIDV'),
  AppRecipient(name: 'Bùi Ngọc Lan', accountNumber: '3216549870', bankName: 'VPB'),
];

const _demoCurrencies = [
  AppCurrency(code: 'USD', name: 'Đô la Mỹ', flag: '🇺🇸', rateToVnd: 25430),
  AppCurrency(code: 'VND', name: 'Việt Nam Đồng', flag: '🇻🇳', rateToVnd: 1),
  AppCurrency(code: 'EUR', name: 'Euro', flag: '🇪🇺', rateToVnd: 27750),
  AppCurrency(code: 'JPY', name: 'Yên Nhật', flag: '🇯🇵', rateToVnd: 166.5),
  AppCurrency(code: 'SGD', name: 'Đô la Singapore', flag: '🇸🇬', rateToVnd: 19120),
];

/// Demo: tỷ giá nhảy nhẹ mỗi 3 giây.
Stream<Map<String, double>> _demoRateStream() {
  final rnd = math.Random();
  return Stream.periodic(const Duration(seconds: 3), (_) => {
        for (final c in _demoCurrencies)
          if (c.code != 'VND') c.code: c.rateToVnd * (1 + (rnd.nextDouble() - 0.5) * 0.004),
      });
}

const _demoWheel = [
  AppWheelSegment('10K', color: Color(0xFFEF4444), icon: Icons.paid_rounded),
  AppWheelSegment('Chúc may mắn', color: Color(0xFFF59E0B)),
  AppWheelSegment('50K', color: Color(0xFF10B981), icon: Icons.paid_rounded),
  AppWheelSegment('Free ship', color: Color(0xFF3B82F6), icon: Icons.local_shipping_rounded),
  AppWheelSegment('20K', color: Color(0xFF8B5CF6), icon: Icons.paid_rounded),
  AppWheelSegment('Thêm lượt', color: Color(0xFFEC4899), icon: Icons.replay_rounded),
  AppWheelSegment('100K', color: Color(0xFF14B8A6), icon: Icons.paid_rounded),
  AppWheelSegment('Voucher', color: Color(0xFFF97316), icon: Icons.local_offer_rounded),
];
