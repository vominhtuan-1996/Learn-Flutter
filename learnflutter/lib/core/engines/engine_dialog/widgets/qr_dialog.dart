import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:share_plus/share_plus.dart';

/// Dialog hiển thị mã QR thanh toán / nhận tiền:
/// - Khung QR có tia quét chạy qua + góc khung nhấp nháy.
/// - Đếm ngược hết hạn; hết hạn → QR mờ đi + nút "Làm mới", mã mới lật vào (3D).
/// - Chia sẻ cả thẻ QR thành ảnh, sao chép số tài khoản.
class AppQrDialog extends StatefulWidget {
  const AppQrDialog({
    super.key,
    required this.data,
    this.title = 'Mã QR nhận tiền',
    this.accountName,
    this.accountNumber,
    this.amount,
    this.currency = '₫',
    this.expiresIn,
    this.onRefresh,
    this.logo,
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  });

  /// Nội dung QR (VietQR / EMVCo string, link thanh toán...).
  final String data;
  final String title;
  final String? accountName;

  /// Hiện kèm nút sao chép.
  final String? accountNumber;
  final num? amount;
  final String currency;

  /// Null → không hết hạn.
  final Duration? expiresIn;

  /// Sinh mã mới khi hết hạn — null → ẩn nút làm mới.
  final Future<String> Function()? onRefresh;

  /// Logo giữa QR (dùng mức sửa lỗi H).
  final ImageProvider? logo;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppQrDialog> createState() => _AppQrDialogState();
}

class _AppQrDialogState extends State<AppQrDialog>
    with TickerProviderStateMixin {
  late String _data = widget.data;
  late final AnimationController _scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  /// 0 → 1 flip when a fresh code arrives.
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: 1,
  );
  Timer? _ticker;
  Duration _left = Duration.zero;
  bool _refreshing = false;
  bool _capturing = false;
  final _cardKey = GlobalKey();

  bool get _expired => widget.expiresIn != null && _left <= Duration.zero;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _scan.stop();
    } else if (!_scan.isAnimating && !_expired) {
      _scan.repeat();
    }
  }

  void _startCountdown() {
    final ttl = widget.expiresIn;
    if (ttl == null) return;
    final deadline = DateTime.now().add(ttl);
    _left = ttl;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      // Tick down, but never above the wall-clock remainder — stays right after the
      // app was backgrounded (timer paused, clock kept going).
      final wall = deadline.difference(DateTime.now());
      final next = _left - const Duration(seconds: 1);
      final left = wall < next ? wall : next;
      setState(() => _left = left.isNegative ? Duration.zero : left);
      if (_expired) {
        t.cancel();
        _scan.stop();
        DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
      }
    });
  }

  Future<void> _refresh() async {
    if (widget.onRefresh == null || _refreshing) return;
    setState(() => _refreshing = true);
    try {
      final fresh = await widget.onRefresh!();
      if (!mounted) return;
      setState(() => _data = fresh);
      _startCountdown();
      if (!MediaQuery.of(context).disableAnimations) {
        _scan.repeat();
        _flip.forward(from: 0);
      }
      DialogFeedback.haptic(DialogHaptic.medium, enabled: widget.haptics);
    } catch (_) {
      // Keep the expired state; the user can try again.
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _share() async {
    setState(() => _capturing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final file =
          File('${dir.path}/qr_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());
      if (mounted) setState(() => _capturing = false);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: widget.title,
      ));
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  void _copyAccount() {
    Clipboard.setData(ClipboardData(text: widget.accountNumber!));
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Đã sao chép số tài khoản')),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _scan.dispose();
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            key: _cardKey,
            child: Container(
              // Solid background so the shared PNG isn't transparent.
              color: DialogSurface.isDark(context)
                  ? const Color(0xFF1E293B)
                  : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  if (widget.amount != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${formatDialogAmount(widget.amount!)} ${widget.currency}',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: widget.accentColor,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _buildQr(),
                  if (widget.accountName != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      widget.accountName!,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: text,
                      ),
                    ),
                  ],
                  if (widget.accountNumber != null)
                    Text(
                      widget.accountNumber!,
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                ],
              ),
            ),
          ),
          if (widget.expiresIn != null) ...[
            const SizedBox(height: 12),
            _buildCountdown(muted),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              if (widget.accountNumber != null) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copyAccount,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Sao chép'),
                    style: _outlined(),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: FilledButton.icon(
                  onPressed: _expired ? null : _share,
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: const Text('Chia sẻ'),
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  ButtonStyle _outlined() => OutlinedButton.styleFrom(
        foregroundColor: widget.accentColor,
        side: BorderSide(color: widget.accentColor.withValues(alpha: 0.5)),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      );

  Widget _buildQr() {
    const size = 220.0;
    final qr = PrettyQrView.data(
      data: _data,
      errorCorrectLevel:
          widget.logo != null ? QrErrorCorrectLevel.H : QrErrorCorrectLevel.M,
      decoration: PrettyQrDecoration(
        shape: const PrettyQrSmoothSymbol(color: Color(0xFF0F172A)),
        image: widget.logo == null
            ? null
            : PrettyQrDecorationImage(image: widget.logo!),
      ),
    );

    return AnimatedBuilder(
      animation: Listenable.merge([_scan, _flip]),
      builder: (context, _) {
        final f = Curves.easeOutBack.transform(_flip.value);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateY((1 - f) * math.pi / 2),
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // QR on white with breathing room — scanners need contrast.
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ImageFiltered(
                    enabled: _expired,
                    imageFilter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: qr,
                  ),
                ),
                if (!_capturing)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _ScanFramePainter(
                        color: widget.accentColor,
                        scan: _expired ? -1 : _scan.value,
                      ),
                    ),
                  ),
                if (_expired) _buildExpiredOverlay(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildExpiredOverlay() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Mã đã hết hạn',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          if (widget.onRefresh != null) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _refreshing ? null : _refresh,
              icon: _refreshing
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Làm mới'),
              style: FilledButton.styleFrom(
                backgroundColor: widget.accentColor,
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCountdown(Color muted) {
    final total = widget.expiresIn!.inSeconds;
    final frac = total == 0 ? 0.0 : _left.inSeconds / total;
    final urgent = _left.inSeconds <= 30 && !_expired;
    final color = urgent ? const Color(0xFFDC2626) : muted;
    final mm = _left.inMinutes.toString().padLeft(2, '0');
    final ss = (_left.inSeconds % 60).toString().padLeft(2, '0');
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(
            value: frac,
            strokeWidth: 2.2,
            color: urgent ? color : widget.accentColor,
            backgroundColor: muted.withValues(alpha: 0.2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _expired ? 'Mã QR đã hết hạn' : 'Hết hạn sau $mm:$ss',
          style: TextStyle(
            fontSize: 13,
            color: color,
            fontWeight: urgent ? FontWeight.w600 : null,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Corner brackets + a glowing line sweeping down over the QR.
class _ScanFramePainter extends CustomPainter {
  _ScanFramePainter({required this.color, required this.scan});

  final Color color;

  /// 0..1 sweep position; < 0 hides the line (expired).
  final double scan;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final len = w * 0.16;
    const r = 20.0;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final (x, y, sx, sy) in [
      (0.0, 0.0, 1.0, 1.0),
      (w, 0.0, -1.0, 1.0),
      (0.0, w, 1.0, -1.0),
      (w, w, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y + sy * len)
          ..lineTo(x, y + sy * r)
          ..arcToPoint(
            Offset(x + sx * r, y),
            radius: const Radius.circular(r),
            clockwise: sx * sy > 0,
          )
          ..lineTo(x + sx * len, y),
        p,
      );
    }
    if (scan < 0) return;
    final y = 14 + (w - 28) * Curves.easeInOut.transform(scan);
    final glow = Rect.fromLTWH(14, y - 24, w - 28, 24);
    canvas.drawRect(
      glow,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.22)],
        ).createShader(glow),
    );
    canvas.drawLine(
      Offset(14, y),
      Offset(w - 14, y),
      Paint()
        ..strokeWidth = 2
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_ScanFramePainter old) =>
      old.scan != scan || old.color != color;
}
