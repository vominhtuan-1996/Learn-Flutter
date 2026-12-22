import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Giọt lỏng ánh ngọc trai vẽ bằng fragment shader (shaders/liquid_loader.frag).
/// Màu ăn theo [ColorScheme.primary] và độ sáng/tối của theme; đứng yên khi người dùng
/// bật giảm chuyển động. Trong lúc shader đang nạp (lần đầu) hiện vòng xoay hệ thống.
class LiquidLoader extends StatefulWidget {
  const LiquidLoader({super.key, this.size = 112, this.color, this.period = const Duration(milliseconds: 3200)});

  final double size;

  /// Mặc định: primary của theme.
  final Color? color;

  /// Thời gian một vòng chuyển động (chậm = dịu mắt hơn).
  final Duration period;

  @override
  State<LiquidLoader> createState() => _LiquidLoaderState();
}

class _LiquidLoaderState extends State<LiquidLoader> with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _program;
  late final _loop = AnimationController(vsync: this, duration: widget.period);
  ui.FragmentProgram? _loaded;

  @override
  void initState() {
    super.initState();
    _program ??= ui.FragmentProgram.fromAsset('shaders/liquid_loader.frag');
    _program!.then((p) {
      if (mounted) setState(() => _loaded = p);
    }, onError: (Object e) => debugPrint('LiquidLoader: không nạp được shader: $e'));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final program = _loaded;
    return SizedBox.square(
      dimension: widget.size,
      child: program == null
          ? Center(child: SizedBox.square(dimension: widget.size * 0.35, child: const CircularProgressIndicator()))
          : RepaintBoundary(
              child: CustomPaint(
                painter: LiquidPainter(
                  program: program,
                  loop: _loop,
                  tint: widget.color ?? theme.colorScheme.primary,
                  dark: theme.brightness == Brightness.dark,
                ),
              ),
            ),
    );
  }
}

/// Painter dùng lại được (ví dụ trong thư viện hiệu ứng loading).
class LiquidPainter extends CustomPainter {
  LiquidPainter({required this.program, required this.loop, required this.tint, required this.dark})
      : super(repaint: loop);

  final ui.FragmentProgram program;
  final Animation<double> loop;
  final Color tint;
  final bool dark;

  static void paintFrame(Canvas canvas, Size size, ui.FragmentProgram program, double t, Color tint, bool dark) {
    final shader = program.fragmentShader()
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, t)
      ..setFloat(3, tint.r)
      ..setFloat(4, tint.g)
      ..setFloat(5, tint.b)
      ..setFloat(6, dark ? 1 : 0);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (!size.isEmpty) paintFrame(canvas, size, program, loop.value, tint, dark);
  }

  @override
  bool shouldRepaint(LiquidPainter old) => old.tint != tint || old.dark != dark || old.program != program;
}

/// Điều khiển dialog đang mở: đổi lời nhắn hoặc đóng.
class LiquidLoadingHandle {
  LiquidLoadingHandle._(this._navigator, String? message) : message = ValueNotifier(message);

  final NavigatorState _navigator;
  final ValueNotifier<String?> message;
  bool _closed = false;
  Route<void>? _route;

  bool get isOpen => !_closed;

  void close() {
    if (_closed) return;
    _closed = true;
    final route = _route;
    if (route != null && route.isActive) _navigator.removeRoute(route);
  }
}

/// Dialog loading với giọt lỏng: thẻ bo tròn trên nền mờ, hiện bằng hiệu ứng phóng nhẹ.
///
/// ```dart
/// final result = await LiquidLoadingDialog.during(context, api.fetch(), message: 'Đang đồng bộ…');
/// // hoặc tự điều khiển:
/// final h = LiquidLoadingDialog.show(context, message: 'Đang tải');
/// h.message.value = 'Sắp xong…';
/// h.close();
/// ```
class LiquidLoadingDialog {
  LiquidLoadingDialog._();

  static LiquidLoadingHandle show(BuildContext context, {String? message, VoidCallback? onCancel}) {
    final navigator = Navigator.of(context, rootNavigator: true);
    final handle = LiquidLoadingHandle._(navigator, message);
    final route = RawDialogRoute<void>(
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.28),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (context, _, __) => _LiquidDialogCard(
        message: handle.message,
        onCancel: onCancel == null
            ? null
            : () {
                handle.close();
                onCancel();
              },
      ),
      transitionBuilder: (context, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
        return BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 6 * anim.value, sigmaY: 6 * anim.value),
          child: FadeTransition(
            opacity: anim,
            child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(curved), child: child),
          ),
        );
      },
    );
    handle._route = route;
    navigator.push(route);
    return handle;
  }

  /// Hiện dialog trong lúc [future] chạy; luôn đóng kể cả khi lỗi, rồi trả kết quả / ném lại lỗi.
  static Future<T> during<T>(BuildContext context, Future<T> future, {String? message}) async {
    final handle = show(context, message: message);
    try {
      return await future;
    } finally {
      handle.close();
    }
  }
}

class _LiquidDialogCard extends StatelessWidget {
  const _LiquidDialogCard({required this.message, this.onCancel});

  final ValueNotifier<String?> message;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: theme.colorScheme.surface.withValues(alpha: 0.92),
          elevation: 12,
          shadowColor: Colors.black38,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 200, maxWidth: 260),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              child: ValueListenableBuilder<String?>(
                valueListenable: message,
                builder: (context, text, _) => Semantics(
                  liveRegion: true,
                  label: text ?? 'Đang tải',
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const LiquidLoader(size: 112),
                      if (text != null) ...[
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            text,
                            key: ValueKey(text),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                      if (onCancel != null) ...[
                        const SizedBox(height: 8),
                        TextButton(onPressed: onCancel, child: const Text('Huỷ')),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
