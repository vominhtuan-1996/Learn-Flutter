import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';

/// Trạng thái giao dịch — quyết định màu, icon, hiệu ứng và nút mặc định.
enum AppTransactionStatus { success, failed, pending }

extension AppTransactionStatusX on AppTransactionStatus {
  Color get accent => switch (this) {
        AppTransactionStatus.success => const Color(0xFF16A34A),
        AppTransactionStatus.failed => const Color(0xFFDC2626),
        AppTransactionStatus.pending => const Color(0xFFF59E0B),
      };

  String get defaultTitle => switch (this) {
        AppTransactionStatus.success => 'Giao dịch thành công',
        AppTransactionStatus.failed => 'Giao dịch thất bại',
        AppTransactionStatus.pending => 'Giao dịch đang xử lý',
      };

  String get defaultDoneText => switch (this) {
        AppTransactionStatus.success => 'Hoàn tất',
        AppTransactionStatus.failed => 'Đóng',
        AppTransactionStatus.pending => 'Đã hiểu',
      };
}

/// Kết quả cuối của một giao dịch pending — truyền qua [AppTransactionDialog.result].
class AppTransactionResult {
  const AppTransactionResult.success({this.message})
      : status = AppTransactionStatus.success;
  const AppTransactionResult.failed({this.message})
      : status = AppTransactionStatus.failed;

  final AppTransactionStatus status;

  /// Ghi chú hiển thị sau khi chuyển trạng thái (vd lý do thất bại). Null → ẩn khung.
  final String? message;
}

/// `t` remapped to 0..1 inside [a, b].
double _iv(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

/// Dialog kết quả giao dịch kiểu fintech hiện đại (thành công / thất bại / đang xử lý):
/// - Card 3D lật vào (perspective rotateX), nghiêng theo cảm biến + kéo tay, có vệt sáng gloss.
/// - Icon theo trạng thái: check tự vẽ + sparkle burst / X tự vẽ + rung lắc / đồng hồ + vòng xoay.
/// - Số tiền đếm tăng dần, biên lai dạng vé (notch + đường gạch đứt).
///
/// Tôn trọng "Reduce Motion" của hệ thống: tắt sparkle, tilt và rút ngắn animation.
class AppTransactionDialog extends StatefulWidget {
  const AppTransactionDialog({
    super.key,
    required this.amount,
    this.status = AppTransactionStatus.success,
    this.currency = '₫',
    this.title,
    this.subtitle,
    this.message,
    this.details = const [],
    this.transactionId,
    this.accentColor,
    this.doneText,
    this.shareText = 'Chia sẻ',
    this.retryText = 'Thử lại',
    this.onDone,
    this.onShare,
    this.onRetry,
    this.showConfetti = true,
    this.enableTilt = true,
    this.result,
    this.autoCloseAfter,
    this.shareReceiptImage = false,
    this.playSound = true,
    this.haptics = true,
    this.swipeToDismiss = true,
    this.unknownResultText =
        'Chưa nhận được kết quả. Vui lòng kiểm tra lịch sử giao dịch trước khi thực hiện lại.',
  });

  final num amount;
  final AppTransactionStatus status;
  final String currency;

  /// Null → tiêu đề mặc định theo [status].
  final String? title;
  final String? subtitle;

  /// Ghi chú nổi bật trong khung màu — lý do thất bại, thông báo chờ xử lý...
  final String? message;

  /// Các dòng chi tiết: (nhãn, giá trị), vd `('Người nhận', 'NGUYEN VAN A')`.
  final List<(String, String)> details;

  /// Mã giao dịch — tap để copy.
  final String? transactionId;

  /// Null → màu mặc định theo [status].
  final Color? accentColor;
  final String? doneText;
  final String shareText;
  final String retryText;
  final VoidCallback? onDone;

  /// Nút phụ khi success — null → ẩn.
  final VoidCallback? onShare;

  /// Nút phụ khi failed — null → ẩn.
  final VoidCallback? onRetry;

  /// Sparkle burst (chỉ khi success).
  final bool showConfetti;

  /// Nghiêng card theo cảm biến / kéo tay.
  final bool enableTilt;

  /// Chỉ dùng khi [status] là pending: khi Future hoàn tất, dialog morph sang
  /// success/failed tại chỗ. Future lỗi → giữ pending, hiện [unknownResultText]
  /// (không kết luận thất bại khi chưa rõ kết quả).
  final Future<AppTransactionResult>? result;
  final String unknownResultText;

  /// Tự đóng sau khoảng thời gian này khi đã có kết quả (không áp dụng lúc pending).
  /// Nút chính hiện vòng đếm ngược; chạm/kéo card sẽ tạm dừng.
  final Duration? autoCloseAfter;

  /// Success: nút Chia sẻ chụp biên lai thành ảnh PNG và mở share sheet.
  final bool shareReceiptImage;

  /// Chime thành công / thất bại.
  final bool playSound;

  /// Rung phản hồi.
  final bool haptics;

  /// Vuốt card xuống để đóng (rơi ra sau theo 3D).
  final bool swipeToDismiss;

  @override
  State<AppTransactionDialog> createState() => _AppTransactionDialogState();
}

class _AppTransactionDialogState extends State<AppTransactionDialog>
    with TickerProviderStateMixin {
  // ponytail: one controller + Intervals orchestrates the whole entrance.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  late final Animation<double> _flip = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
  );
  late final Animation<double> _checkCircle = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.2, 0.5, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _checkMark = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.42, 0.62, curve: Curves.easeOut),
  );
  late final Animation<double> _rings = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
  );
  late final Animation<double> _amount = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.45, 0.9, curve: Curves.easeOutCubic),
  );

  /// Loops forever while pending (clock hand + spinner).
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final Animation<double> _shake = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.55, 0.85),
  );

  /// Pending → result morph. Stays at 1 (idle) unless a result arrives.
  late final AnimationController _morph = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
    value: 1,
  )..addListener(() => setState(() {}));

  late AppTransactionStatus _status = widget.status;
  bool _fromPending = false;
  bool _resolved = false;
  String? _resultMessage;

  String? get _message => _resolved ? _resultMessage : widget.message;

  /// Pending stays visible at least this long, so a fast API doesn't flash.
  static const _minPending = Duration(milliseconds: 1600);

  Color get _accent {
    if (widget.accentColor != null) return widget.accentColor!;
    if (!_fromPending) return _status.accent;
    final t = Curves.easeInOut.transform(_iv(_morph.value, 0.2, 0.55));
    return Color.lerp(AppTransactionStatus.pending.accent, _status.accent, t)!;
  }

  bool get _sparkle =>
      widget.showConfetti && _status == AppTransactionStatus.success;

  StreamSubscription<AccelerometerEvent>? _sensorSub;
  Offset _sensorTilt = Offset.zero; // radians (x = rotateY, y = rotateX)
  Offset _dragTilt = Offset.zero;

  // Swipe-down dismiss.
  double _dismissDy = 0;
  static const _dismissDistance = 140.0;
  late final AnimationController _drag = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  )..addListener(() => setState(() => _dismissDy = _dragAnim.value));
  Animation<double> _dragAnim = const AlwaysStoppedAnimation(0);

  // Auto-close countdown.
  late final AnimationController _autoClose = AnimationController(
    vsync: this,
    duration: widget.autoCloseAfter ?? Duration.zero,
  )
    ..addListener(() => setState(() {}))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _close(widget.onDone);
    });

  // Receipt capture.
  final _receiptKey = GlobalKey();
  bool _capturing = false;
  bool _reduceMotion = false;

  static const _maxTilt = 0.22;

  // Ticket notch follows the dashed divider, whatever the content height.
  final _cardKey = GlobalKey();
  final _dividerKey = GlobalKey();
  double _notchY = 0;

  void _measureNotch() {
    final card = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final divider =
        _dividerKey.currentContext?.findRenderObject() as RenderBox?;
    if (card == null || divider == null || !card.hasSize) return;
    final y = divider.localToGlobal(Offset.zero, ancestor: card).dy;
    if ((y - _notchY).abs() > 0.5) setState(() => _notchY = y);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (_intro.status != AnimationStatus.dismissed) return;
    _reduceMotion = reduce;
    _start();
  }

  void _start() {
    _feedback(_status, sound: false);
    if (_status != AppTransactionStatus.pending) {
      // Chime lands with the mark drawing in.
      Future.delayed(
        _reduceMotion ? Duration.zero : const Duration(milliseconds: 650),
        () => DialogFeedback.play(_soundFor(_status), enabled: _soundOn),
      );
    }
    if (_reduceMotion) {
      _intro.value = 1;
      _listenResult();
      _startAutoClose();
      return;
    }
    _intro.forward().whenComplete(_startAutoClose);
    if (_status == AppTransactionStatus.pending) _loop.repeat();
    _listenResult();
    if (_sparkle) {
      Future.delayed(const Duration(milliseconds: 720), () {
        if (mounted) _confetti.forward();
      });
    }
    if (widget.enableTilt) {
      _sensorSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          // Gravity vector → tilt, low-pass filtered so the card floats instead of jittering.
          final target = Offset(
            (-e.x / 9.8 * _maxTilt).clamp(-_maxTilt, _maxTilt),
            ((e.y / 9.8 - 0.6) * _maxTilt).clamp(-_maxTilt, _maxTilt),
          );
          setState(() => _sensorTilt = Offset.lerp(_sensorTilt, target, 0.12)!);
        },
        onError: (_) => _sensorSub?.cancel(), // simulator / no sensor
        cancelOnError: true,
      );
    }
  }

  void _listenResult() {
    final result = widget.result;
    if (result == null || _status != AppTransactionStatus.pending) return;
    Future.wait<Object?>([result, Future<void>.delayed(_minPending)]).then(
      (v) => _applyResult(v.first! as AppTransactionResult),
      onError: (Object _) {
        if (!mounted) return;
        setState(() {
          _resolved = true;
          _resultMessage = widget.unknownResultText;
        });
      },
    );
  }

  void _applyResult(AppTransactionResult r) {
    if (!mounted) return;
    setState(() {
      _status = r.status;
      _fromPending = true;
      _resolved = true;
      _resultMessage = r.message;
    });
    void land() {
      if (!mounted) return;
      _feedback(r.status);
      if (r.status == AppTransactionStatus.success &&
          widget.showConfetti &&
          !_reduceMotion) {
        _confetti.forward(from: 0);
      }
    }

    if (_reduceMotion) {
      _loop.stop();
      land();
      _startAutoClose();
      return;
    }
    _morph.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      _loop.stop();
      _startAutoClose();
    });
    // Feedback lands with the mark, not when the morph starts.
    Future.delayed(_morph.duration! * 0.45, land);
  }

  bool get _soundOn => widget.playSound;

  DialogSound _soundFor(AppTransactionStatus s) =>
      s == AppTransactionStatus.failed
          ? DialogSound.failed
          : DialogSound.success;

  void _feedback(AppTransactionStatus s, {bool sound = true}) {
    DialogFeedback.haptic(
      switch (s) {
        AppTransactionStatus.success => DialogHaptic.medium,
        AppTransactionStatus.failed => DialogHaptic.heavy,
        AppTransactionStatus.pending => DialogHaptic.light,
      },
      enabled: widget.haptics,
    );
    if (sound && s != AppTransactionStatus.pending) {
      DialogFeedback.play(_soundFor(s), enabled: _soundOn);
    }
  }

  void _startAutoClose() {
    if (!mounted ||
        widget.autoCloseAfter == null ||
        _status == AppTransactionStatus.pending) {
      return;
    }
    _autoClose.forward();
  }

  void _pauseAutoClose() => _autoClose.stop();

  void _resumeAutoClose() {
    if (_autoClose.value > 0 && !_autoClose.isCompleted) _autoClose.forward();
  }

  void _animateDrag(double to, {VoidCallback? then}) {
    _dragAnim = Tween(begin: _dismissDy, end: to).animate(CurvedAnimation(
      parent: _drag,
      curve: to == 0 ? Curves.easeOutBack : Curves.easeInCubic,
    ));
    _drag.forward(from: 0).whenComplete(() => then?.call());
  }

  void _onPanUpdate(DragUpdateDetails d) {
    setState(() {
      if (widget.enableTilt && !_reduceMotion) {
        _dragTilt = Offset(
          (_dragTilt.dx + d.delta.dx / 300).clamp(-_maxTilt, _maxTilt),
          0,
        );
      }
      if (widget.swipeToDismiss) {
        _dismissDy = math.max(0, _dismissDy + d.delta.dy);
      }
    });
  }

  void _onPanEnd(DragEndDetails d) {
    setState(() => _dragTilt = Offset.zero);
    if (!widget.swipeToDismiss) return _resumeAutoClose();
    if (_dismissDy > _dismissDistance || d.velocity.pixelsPerSecond.dy > 900) {
      DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
      _animateDrag(
        MediaQuery.of(context).size.height,
        then: () => _close(widget.onDone),
      );
    } else {
      _animateDrag(0);
      _resumeAutoClose();
    }
  }

  /// Captures the ticket card (without gloss) as PNG and opens the share sheet.
  Future<void> _shareReceipt() async {
    _pauseAutoClose();
    setState(() => _capturing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _receiptKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final file = File(
          '${dir.path}/receipt_${widget.transactionId ?? DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());
      if (mounted) setState(() => _capturing = false);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text:
            '${_status.defaultTitle} • ${formatDialogAmount(widget.amount)} ${widget.currency}',
      ));
    } finally {
      if (mounted) setState(() => _capturing = false);
      _resumeAutoClose();
    }
  }

  @override
  void dispose() {
    _sensorSub?.cancel();
    _intro.dispose();
    _confetti.dispose();
    _loop.dispose();
    _morph.dispose();
    _drag.dispose();
    _autoClose.dispose();
    super.dispose();
  }

  bool _closed = false;

  void _close(VoidCallback? then) {
    if (_closed || !mounted) return;
    _closed = true;
    _autoClose.stop();
    Navigator.of(context).pop();
    then?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tilt = Offset(
      (_sensorTilt.dx + _dragTilt.dx).clamp(-_maxTilt, _maxTilt),
      _sensorTilt.dy.clamp(-_maxTilt, _maxTilt),
    );
    // Swipe-down: card drops and tips back, fading out.
    final dismissT = (_dismissDy / 500).clamp(0.0, 1.0);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              GestureDetector(
                onPanStart: (_) => _pauseAutoClose(),
                onPanUpdate: _onPanUpdate,
                onPanEnd: _onPanEnd,
                onTapDown: (_) => _pauseAutoClose(),
                onTapUp: (_) => _resumeAutoClose(),
                // Child buttons win the arena → we get a cancel, not an up.
                onTapCancel: _resumeAutoClose,
                child: AnimatedBuilder(
                  animation: _flip,
                  builder: (context, child) {
                    final t = _flip.value;
                    return Opacity(
                      opacity: (t * (1 - dismissT)).clamp(0.0, 1.0),
                      child: TweenAnimationBuilder<Offset>(
                        tween: Tween(end: tilt),
                        duration: const Duration(milliseconds: 180),
                        builder: (context, tl, child) => Transform.translate(
                          offset: Offset(0, _dismissDy),
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0015)
                              ..rotateX((1 - t) * -1.1 + tl.dy - dismissT * 0.6)
                              ..rotateY(tl.dx)
                              ..scaleByDouble(
                                  _cardScale(t), _cardScale(t), 1, 1),
                            child: RepaintBoundary(
                              key: _receiptKey,
                              child: _buildCard(isDark, tl),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_sparkle && !_reduceMotion)
                Positioned(
                  top: 80, // check mark centre
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _confetti,
                      builder: (_, __) => CustomPaint(
                        size: Size.zero,
                        painter: _SparkleBurstPainter(
                          _confetti.value,
                          _accent,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Entrance grow + small "bump" when the pending result lands.
  double _cardScale(double flip) {
    final bump = _fromPending
        ? 0.035 * math.sin(math.pi * _iv(_morph.value, 0.4, 0.7))
        : 0.0;
    return 0.85 + 0.15 * flip + bump;
  }

  Widget _buildCard(bool isDark, Offset tilt) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureNotch();
    });

    return ClipPath(
      clipper: _TicketClipper(notchY: _notchY, notchRadius: 12),
      child: Container(
        key: _cardKey,
        decoration: BoxDecoration(
          color: cardColor,
          boxShadow: [
            BoxShadow(
              color: _accent.withValues(alpha: 0.25),
              blurRadius: 40,
              offset: Offset(-tilt.dx * 60, 20 - tilt.dy * 60),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Accent glow header
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: const Alignment(0, -0.2),
                    colors: [
                      _accent.withValues(alpha: isDark ? 0.25 : 0.12),
                      cardColor.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildCheck(),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: _slideFade,
                    child: Text(
                      // Custom title only applies to the initial status.
                      _fromPending
                          ? _status.defaultTitle
                          : widget.title ?? _status.defaultTitle,
                      key: ValueKey(_status),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedBuilder(
                    animation: _amount,
                    builder: (_, __) => Text(
                      '${formatDialogAmount(widget.amount * _amount.value)} ${widget.currency}',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        // Failed: money did not move — muted + struck through.
                        color: _status == AppTransactionStatus.failed
                            ? mutedColor
                            : textColor,
                        decoration: _status == AppTransactionStatus.failed
                            ? TextDecoration.lineThrough
                            : null,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (widget.subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: mutedColor),
                    ),
                  ],
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: _slideFade,
                      child: _message == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              key: ValueKey((_status, _message)),
                              padding: const EdgeInsets.only(top: 16),
                              child: _buildMessage(isDark),
                            ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  CustomPaint(
                    key: _dividerKey,
                    size: const Size(double.infinity, 1),
                    painter: _DashPainter(mutedColor.withValues(alpha: 0.4)),
                  ),
                  const SizedBox(height: 16),
                  ..._buildDetails(textColor, mutedColor),
                  const SizedBox(height: 20),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: _slideFade,
                    child: KeyedSubtree(
                      key: ValueKey(_status),
                      child: _buildActions(),
                    ),
                  ),
                ],
              ),
            ),
            // Gloss highlight following the tilt — sells the 3D (hidden in shared image).
            if (!_capturing)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(-1 + tilt.dx * 6, -1 + tilt.dy * 6),
                        end: Alignment(1 + tilt.dx * 6, 1 + tilt.dy * 6),
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: isDark ? 0.06 : 0.35),
                          Colors.white.withValues(alpha: 0),
                        ],
                        stops: const [0.35, 0.5, 0.65],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheck() {
    return SizedBox(
      width: 96,
      height: 96,
      child: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        builder: (_, __) {
          // Failed: decaying horizontal shake — the "nope" head-shake.
          final p = _fromPending ? _iv(_morph.value, 0.7, 0.95) : _shake.value;
          final dx = _status == AppTransactionStatus.failed && p > 0 && p < 1
              ? math.sin(p * math.pi * 6) * 8 * (1 - p)
              : 0.0;
          return Transform.translate(
            offset: Offset(dx, 0),
            child: CustomPaint(
              painter: _StatusIconPainter(
                status: _status,
                color: _accent,
                circle: _fromPending ? 1 : _checkCircle.value,
                mark: _checkMark.value,
                rings: _rings.value,
                loop: _loop.value,
                morph: _fromPending ? _morph.value : 1,
              ),
            ),
          );
        },
      ),
    );
  }

  static Widget _slideFade(Widget child, Animation<double> a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.25), end: Offset.zero)
              .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
      );

  Widget _buildMessage(bool isDark) {
    final icon = switch (_status) {
      AppTransactionStatus.success => Icons.check_circle_outline_rounded,
      AppTransactionStatus.failed => Icons.error_outline_rounded,
      AppTransactionStatus.pending => Icons.schedule_rounded,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _message!,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: isDark ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDetails(Color textColor, Color mutedColor) {
    final rows = <Widget>[
      for (final (label, value) in widget.details)
        _DetailRow(
            label: label,
            value: value,
            textColor: textColor,
            mutedColor: mutedColor),
      if (widget.transactionId != null)
        _DetailRow(
          label: 'Mã giao dịch',
          value: widget.transactionId!,
          textColor: textColor,
          mutedColor: mutedColor,
          trailing: Icon(Icons.copy_rounded, size: 14, color: mutedColor),
          onTap: () {
            Clipboard.setData(ClipboardData(text: widget.transactionId!));
            DialogFeedback.haptic(DialogHaptic.selection,
                enabled: widget.haptics);
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(content: Text('Đã sao chép mã giao dịch')),
            );
          },
        ),
    ];
    if (_reduceMotion) return rows;
    return rows
        .animate(interval: 60.ms, delay: 900.ms)
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.3, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _buildActions() {
    final done = FilledButton(
      onPressed: () => _close(widget.onDone),
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_autoClose.isAnimating || _autoClose.value > 0) ...[
            SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                value: 1 - _autoClose.value,
                strokeWidth: 2.2,
                color: Colors.white,
                backgroundColor: Colors.white24,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            widget.doneText ?? _status.defaultDoneText,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (_autoClose.isAnimating || _autoClose.value > 0)
            Text(
              ' (${((1 - _autoClose.value) * widget.autoCloseAfter!.inMilliseconds / 1000).ceil()}s)',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
        ],
      ),
    );
    final (VoidCallback?, IconData, String) secondary = switch (_status) {
      AppTransactionStatus.success => (
          widget.shareReceiptImage
              ? () async {
                  await _shareReceipt();
                  widget.onShare?.call();
                }
              : widget.onShare,
          Icons.ios_share_rounded,
          widget.shareText
        ),
      AppTransactionStatus.failed => (
          widget.onRetry == null ? null : () => _close(widget.onRetry),
          Icons.refresh_rounded,
          widget.retryText,
        ),
      AppTransactionStatus.pending => (null, Icons.close, ''),
    };
    if (secondary.$1 == null) return done;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: secondary.$1,
            icon: Icon(secondary.$2, size: 18),
            label: Text(secondary.$3),
            style: OutlinedButton.styleFrom(
              foregroundColor: _accent,
              side: BorderSide(color: _accent.withValues(alpha: 0.5)),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: done),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.textColor,
    required this.mutedColor,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String value;
  final Color textColor;
  final Color mutedColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Text(label, style: TextStyle(fontSize: 13, color: mutedColor)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 6), trailing!],
          ],
        ),
      ),
    );
  }
}

// ── Painters ───────────────────────────────────────────────────────────────

class _StatusIconPainter extends CustomPainter {
  _StatusIconPainter({
    required this.status,
    required this.color,
    required this.circle,
    required this.mark,
    required this.rings,
    required this.loop,
    this.morph = 1,
  });

  final AppTransactionStatus status;
  final Color color;
  final double circle, mark, rings, loop;

  /// < 1 while morphing pending → [status]; 1 when idle.
  final double morph;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 * 0.62;
    final pending = status == AppTransactionStatus.pending;
    final morphing = !pending && morph < 1;
    final pendingColor = AppTransactionStatus.pending.accent;

    // Timeline of the pending → result morph (all 0..1).
    final close = _iv(morph, 0.0, 0.35); // spinner closes into full ring
    final ringFade = 1 - _iv(morph, 0.3, 0.45);
    final clockFade = 1 - _iv(morph, 0.1, 0.3);
    final squash = math.sin(math.pi * _iv(morph, 0.1, 0.35));
    final pop = math.sin(math.pi * _iv(morph, 0.35, 0.6));

    if (pending) {
      _paintSpinner(canvas, c, r, color, math.pi * 1.2, 1);
    } else if (morphing) {
      _paintSpinner(
        canvas,
        c,
        r,
        pendingColor,
        math.pi * (1.2 + 0.8 * Curves.easeIn.transform(close)),
        ringFade,
      );
    }
    final ripple = morphing ? _iv(morph, 0.5, 1) : rings;
    if (!pending) _paintRipples(canvas, c, r, ripple);

    // Filled disc: pops in on entrance; squash → pop + colour shift on morph.
    final discColor = morphing
        ? Color.lerp(pendingColor, color, _iv(morph, 0.2, 0.5))!
        : color;
    final scale = morphing
        ? 1 - 0.12 * squash + 0.12 * pop
        : Curves.elasticOut.transform(circle.clamp(0.0, 1.0)) * circle.sign;
    canvas.drawCircle(
      c,
      r * scale,
      Paint()
        ..shader = RadialGradient(
          colors: [Color.lerp(discColor, Colors.white, 0.25)!, discColor],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;

    if (pending || (morphing && clockFade > 0)) {
      _paintClock(canvas, c, r, stroke, pending ? mark : clockFade);
    }
    final markT =
        morphing ? Curves.easeOut.transform(_iv(morph, 0.45, 0.75)) : mark;
    if (pending || markT <= 0) return;
    stroke
      ..strokeWidth = r * 0.16
      ..color = Colors.white;

    switch (status) {
      case AppTransactionStatus.success:
        _drawProgress(
          canvas,
          Path()
            ..moveTo(c.dx - r * 0.42, c.dy + r * 0.02)
            ..lineTo(c.dx - r * 0.1, c.dy + r * 0.34)
            ..lineTo(c.dx + r * 0.46, c.dy - r * 0.3),
          markT,
          stroke,
        );
      case AppTransactionStatus.failed:
        // Two strokes drawn one after the other.
        final d = r * 0.34;
        _drawProgress(
          canvas,
          Path()
            ..moveTo(c.dx - d, c.dy - d)
            ..lineTo(c.dx + d, c.dy + d),
          (markT * 2).clamp(0.0, 1.0),
          stroke,
        );
        _drawProgress(
          canvas,
          Path()
            ..moveTo(c.dx + d, c.dy - d)
            ..lineTo(c.dx - d, c.dy + d),
          (markT * 2 - 1).clamp(0.0, 1.0),
          stroke,
        );
      case AppTransactionStatus.pending:
        break;
    }
  }

  /// Clock face + minute hand sweeping with the loop.
  void _paintClock(Canvas canvas, Offset c, double r, Paint stroke, double a) {
    final face = r * 0.5;
    stroke
      ..strokeWidth = r * 0.11
      ..color = Colors.white.withValues(alpha: a.clamp(0.0, 1.0));
    canvas.drawCircle(c, face, stroke);
    final minute = loop * math.pi * 2 - math.pi / 2;
    canvas.drawLine(
      c,
      c + Offset(math.cos(minute), math.sin(minute)) * face * 0.72,
      stroke,
    );
    canvas.drawLine(c, c + Offset(face * 0.45, 0), stroke);
  }

  void _drawProgress(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    final metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
  }

  void _paintRipples(Canvas canvas, Offset c, double r, double t) {
    for (var i = 0; i < 2; i++) {
      final p = (t - i * 0.25).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      canvas.drawCircle(
        c,
        r * (1 + p * 0.65),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: (1 - p) * 0.5),
      );
    }
  }

  /// Rotating gradient arc + soft breathing halo around the disc.
  void _paintSpinner(
    Canvas canvas,
    Offset c,
    double r,
    Color tint,
    double sweep,
    double alpha,
  ) {
    final appear = circle.clamp(0.0, 1.0) * alpha;
    if (appear <= 0) return;
    final breathe = 0.5 + 0.5 * math.sin(loop * math.pi * 2);
    canvas.drawCircle(
      c,
      r * (1.18 + 0.08 * breathe),
      Paint()..color = tint.withValues(alpha: 0.12 * appear),
    );
    final rect = Rect.fromCircle(center: c, radius: r * 1.32);
    canvas.drawArc(
      rect,
      loop * math.pi * 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [tint.withValues(alpha: 0), tint.withValues(alpha: appear)],
          stops: [0.0, (sweep / (math.pi * 2)).clamp(0.1, 1.0) * 0.6],
          transform: GradientRotation(loop * math.pi * 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_StatusIconPainter old) =>
      old.circle != circle ||
      old.mark != mark ||
      old.rings != rings ||
      old.loop != loop ||
      old.morph != morph ||
      old.status != status ||
      old.color != color;
}

enum _SparkKind { star, glow, streak }

class _Spark {
  _Spark(math.Random rnd, this.kind)
      : angle = rnd.nextDouble() * math.pi * 2,
        distance = switch (kind) {
          _SparkKind.streak => 90 + rnd.nextDouble() * 60,
          _ => 60 + rnd.nextDouble() * 110,
        },
        size = switch (kind) {
          _SparkKind.star => 7 + rnd.nextDouble() * 9,
          _SparkKind.glow => 3 + rnd.nextDouble() * 5,
          _SparkKind.streak => 14 + rnd.nextDouble() * 14,
        },
        delay = rnd.nextDouble() * 0.18,
        phase = rnd.nextDouble() * math.pi * 2,
        spin = (rnd.nextDouble() - 0.5) * 3,
        tone = rnd.nextInt(4);

  final _SparkKind kind;
  final double angle, distance, size, delay, phase, spin;

  /// 0 accent, 1 light accent, 2 white, 3 gold.
  final int tone;
}

/// Radial sparkle burst: stars twinkle, glows float, streaks shoot out — tinted by the accent.
class _SparkleBurstPainter extends CustomPainter {
  _SparkleBurstPainter(this.t, this.accent);

  final double t;
  final Color accent;

  // ponytail: fixed seed — same burst every time, no per-frame allocation.
  static final _rnd = math.Random(11);
  static final _sparks = [
    for (var i = 0; i < 18; i++) _Spark(_rnd, _SparkKind.star),
    for (var i = 0; i < 22; i++) _Spark(_rnd, _SparkKind.glow),
    for (var i = 0; i < 14; i++) _Spark(_rnd, _SparkKind.streak),
  ];

  Color _color(int tone) => switch (tone) {
        0 => accent,
        1 => Color.lerp(accent, Colors.white, 0.45)!,
        2 => Colors.white,
        _ => const Color(0xFFFDE68A),
      };

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final paint = Paint();
    final glowPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    for (final s in _sparks) {
      final local = ((t - s.delay) / (1 - s.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final travel = Curves.easeOutExpo.transform(local);
      final fade = local < 0.15
          ? local / 0.15
          : 1 - Curves.easeIn.transform((local - 0.15) / 0.85);
      final dir = Offset(math.cos(s.angle), math.sin(s.angle));
      // Gentle upward float instead of falling.
      final pos = dir * s.distance * travel + Offset(0, -18 * local);
      final color = _color(s.tone);

      switch (s.kind) {
        case _SparkKind.star:
          final twinkle = 0.55 + 0.45 * math.sin(local * 14 + s.phase);
          final r = s.size * twinkle * (1 - local * 0.4);
          paint.color = color.withValues(alpha: fade);
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(s.spin * local);
          canvas.drawPath(_star(r), paint);
          canvas.restore();
        case _SparkKind.glow:
          glowPaint.color = color.withValues(alpha: fade * 0.9);
          canvas.drawCircle(pos, s.size * (1 - local * 0.5), glowPaint);
        case _SparkKind.streak:
          // Short trail behind the head, shrinking as it slows down.
          final len = s.size * (1 - travel) + 2;
          final tail = pos - dir * len;
          paint
            ..shader = LinearGradient(
              colors: [
                color.withValues(alpha: 0),
                color.withValues(alpha: fade)
              ],
            ).createShader(Rect.fromPoints(tail, pos))
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(tail, pos, paint);
          paint.shader = null;
      }
    }
  }

  /// 4-point sparkle (concave diamond).
  static Path _star(double r) {
    final k = r * 0.22;
    return Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(k, -k, r, 0)
      ..quadraticBezierTo(k, k, 0, r)
      ..quadraticBezierTo(-k, k, -r, 0)
      ..quadraticBezierTo(-k, -k, 0, -r)
      ..close();
  }

  @override
  bool shouldRepaint(_SparkleBurstPainter old) =>
      old.t != t || old.accent != accent;
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 9) {
      canvas.drawLine(
          Offset(x, 0), Offset(math.min(x + 5, size.width), 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Rounded card with two half-circle notches at [notchY] — boarding-pass look.
class _TicketClipper extends CustomClipper<Path> {
  const _TicketClipper({required this.notchY, required this.notchRadius});

  final double notchY;
  final double notchRadius;

  @override
  Path getClip(Size size) {
    final card = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(24)));
    if (notchY <= 0) return card; // not measured yet
    final y = notchY;
    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: notchRadius))
      ..addOval(
          Rect.fromCircle(center: Offset(size.width, y), radius: notchRadius));
    return Path.combine(PathOperation.difference, card, notches);
  }

  @override
  bool shouldReclip(_TicketClipper old) =>
      old.notchY != notchY || old.notchRadius != notchRadius;
}
