import 'dart:async';
import 'dart:math' as math;

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/shared/widgets/animations/curve_picker.dart';

/// Cách hiển thị: SnackBar gốc (curve cố định trong Flutter), Overlay tự dựng (chỉnh được curve), MaterialBanner.
enum SnackMode { native, overlay, banner }

/// Animation vào/ra của chế độ Overlay.
enum ToastAnim { slide, slideSide, fade, scale, flip }

extension on ToastAnim {
  String get label => switch (this) {
        ToastAnim.slide => 'Trượt dọc',
        ToastAnim.slideSide => 'Trượt ngang',
        ToastAnim.fade => 'Fade',
        ToastAnim.scale => 'Scale',
        ToastAnim.flip => 'Flip 3D',
      };
}

const _types = <String, ContentType>{
  'Success': ContentType.success,
  'Failure': ContentType.failure,
  'Warning': ContentType.warning,
  'Help': ContentType.help,
};

/// Màu override (null = màu mặc định của ContentType).
const _colors = <Color?>[null, Color(0xFF6D28D9), Color(0xFF0F766E), Color(0xFFDB2777), Color(0xFF1F2937)];

class SnackOptions {
  SnackMode mode = SnackMode.overlay;
  String type = 'Success';
  Color? color;
  String title = 'Thành công!';
  String message = 'Dữ liệu đã được lưu. Vuốt hoặc chạm để đóng thông báo này.';

  // Native
  bool floating = true;
  bool withAction = false;
  double nativeSeconds = 4;
  double nativeEnterMs = 250;
  double nativeExitMs = 250;
  DismissDirection dismissDirection = DismissDirection.down;

  // Overlay
  bool top = true;
  ToastAnim anim = ToastAnim.slide;
  final curve = CurveSettings(name: 'easeOutBack');
  double enterMs = 500;
  double exitMs = 250;
  double seconds = 3;
  bool progressBar = true;
  bool swipeToDismiss = true;
  bool tapToDismiss = true;
  bool holdToPause = true;
  bool stack = true;
  double maxStack = 3;
  bool haptic = true;

  /// Chụp lại option tại thời điểm bấm — toast đang hiện không đổi theo khi chỉnh panel.
  _ToastSpec spec() => _ToastSpec(
        content: AwesomeSnackbarContent(
          title: title,
          message: message,
          contentType: _types[type]!,
          color: color,
        ),
        top: top,
        anim: anim,
        curve: curve.curve,
        enter: Duration(milliseconds: enterMs.round()),
        exit: Duration(milliseconds: exitMs.round()),
        display: Duration(milliseconds: (seconds * 1000).round()),
        progressColor: color ?? _types[type]!.color ?? Colors.white,
        progressBar: progressBar,
        swipeToDismiss: swipeToDismiss,
        tapToDismiss: tapToDismiss,
        holdToPause: holdToPause,
      );
}

class AweseomSnackBarExample extends StatefulWidget {
  const AweseomSnackBarExample({super.key});

  @override
  State<AweseomSnackBarExample> createState() => _AweseomSnackBarExampleState();
}

class _AweseomSnackBarExampleState extends State<AweseomSnackBarExample> {
  final _o = SnackOptions();
  final _toasts = ToastController();
  late final _titleCtrl = TextEditingController(text: _o.title);
  late final _messageCtrl = TextEditingController(text: _o.message);

  @override
  void dispose() {
    _toasts.dispose();
    _titleCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  void _update(VoidCallback fn) => setState(fn);

  void _show() {
    if (_o.haptic) HapticFeedback.lightImpact();
    switch (_o.mode) {
      case SnackMode.overlay:
        _toasts.show(context, _o.spec(), maxVisible: _o.stack ? _o.maxStack.round() : 1);
      case SnackMode.native:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              // 3 thuộc tính bắt buộc để AwesomeSnackbarContent hiển thị đúng.
              elevation: 0,
              backgroundColor: Colors.transparent,
              behavior: _o.floating ? SnackBarBehavior.floating : SnackBarBehavior.fixed,
              duration: Duration(milliseconds: (_o.nativeSeconds * 1000).round()),
              dismissDirection: _o.dismissDirection,
              action: _o.withAction ? SnackBarAction(label: 'Hoàn tác', onPressed: () {}) : null,
              content: AwesomeSnackbarContent(
                title: _o.title,
                message: _o.message,
                contentType: _types[_o.type]!,
                color: _o.color,
              ),
            ),
            // Flutter chỉ cho chỉnh duration; curve SnackBar gốc cố định (fastOutSlowIn / easeInOutQuart).
            snackBarAnimationStyle: AnimationStyle(
              duration: Duration(milliseconds: _o.nativeEnterMs.round()),
              reverseDuration: Duration(milliseconds: _o.nativeExitMs.round()),
            ),
          );
      case SnackMode.banner:
        ScaffoldMessenger.of(context)
          ..hideCurrentMaterialBanner()
          ..showMaterialBanner(
            MaterialBanner(
              elevation: 0,
              backgroundColor: Colors.transparent,
              forceActionsBelow: true,
              content: AwesomeSnackbarContent(
                title: _o.title,
                message: _o.message,
                contentType: _types[_o.type]!,
                color: _o.color,
                inMaterialBanner: true,
              ),
              actions: const [SizedBox.shrink()],
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Awesome SnackBar'),
        actions: [
          IconButton(
            tooltip: 'Đóng tất cả',
            icon: const Icon(Icons.clear_all),
            onPressed: () {
              _toasts.dismissAll();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..hideCurrentMaterialBanner();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _show,
        icon: const Icon(Icons.notifications_active_outlined),
        label: const Text('Hiện thông báo'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          SegmentedButton<SnackMode>(
            segments: const [
              ButtonSegment(value: SnackMode.overlay, label: Text('Overlay'), icon: Icon(Icons.layers_outlined)),
              ButtonSegment(
                  value: SnackMode.native, label: Text('SnackBar'), icon: Icon(Icons.call_to_action_outlined)),
              ButtonSegment(value: SnackMode.banner, label: Text('Banner'), icon: Icon(Icons.web_asset)),
            ],
            selected: {_o.mode},
            onSelectionChanged: (v) => _update(() => _o.mode = v.first),
          ),
          const SizedBox(height: 4),
          Text(
            switch (_o.mode) {
              SnackMode.overlay => 'Overlay tự dựng: chỉnh được curve, vị trí, xếp chồng, thanh đếm ngược.',
              SnackMode.native => 'ScaffoldMessenger.showSnackBar: chỉ chỉnh được thời gian animation, curve cố định.',
              SnackMode.banner => 'MaterialBanner với inMaterialBanner: true — hiện dưới AppBar tới khi đóng.',
            },
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          _section('Nội dung'),
          Wrap(
            spacing: 8,
            children: [
              for (final t in _types.keys)
                ChoiceChip(label: Text(t), selected: _o.type == t, onSelected: (_) => _update(() => _o.type = t)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 80, child: Text('Màu')),
              for (final c in _colors)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => _update(() => _o.color = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: c ?? Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _o.color == c ? Theme.of(context).colorScheme.primary : Colors.black26,
                          width: _o.color == c ? 3 : 1,
                        ),
                      ),
                      child: c == null ? const Icon(Icons.auto_awesome, size: 14) : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Tiêu đề', isDense: true, border: OutlineInputBorder()),
            onChanged: (v) => _o.title = v,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _messageCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Nội dung', isDense: true, border: OutlineInputBorder()),
            onChanged: (v) => _o.message = v,
          ),
          _switch('Rung khi hiện', _o.haptic, (v) => _o.haptic = v),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: switch (_o.mode) {
              SnackMode.overlay => _overlayOptions(),
              SnackMode.native => _nativeOptions(),
              SnackMode.banner => const SizedBox(width: double.infinity),
            },
          ),
        ],
      ),
    );
  }

  Widget _overlayOptions() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('Vị trí & animation'),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Trên'), icon: Icon(Icons.vertical_align_top)),
              ButtonSegment(value: false, label: Text('Dưới'), icon: Icon(Icons.vertical_align_bottom)),
            ],
            selected: {_o.top},
            onSelectionChanged: (v) => _update(() => _o.top = v.first),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final a in ToastAnim.values)
                ChoiceChip(label: Text(a.label), selected: _o.anim == a, onSelected: (_) => _update(() => _o.anim = a)),
            ],
          ),
          _section('Curve'),
          CurvePicker(settings: _o.curve, durationMs: _o.enterMs, onChanged: _update),
          _slider('Vào', _o.enterMs, 100, 1500, (v) => _o.enterMs = v, unit: 'ms'),
          _slider('Ra', _o.exitMs, 100, 1000, (v) => _o.exitMs = v, unit: 'ms'),
          _section('Hành vi'),
          _slider('Hiển thị', _o.seconds, 1, 10, (v) => _o.seconds = v, unit: 's', digits: 1),
          _switch('Thanh đếm ngược', _o.progressBar, (v) => _o.progressBar = v),
          _switch('Vuốt ngang để đóng', _o.swipeToDismiss, (v) => _o.swipeToDismiss = v),
          _switch('Chạm để đóng', _o.tapToDismiss, (v) => _o.tapToDismiss = v),
          _switch('Giữ để tạm dừng đếm ngược', _o.holdToPause, (v) => _o.holdToPause = v),
          _switch('Xếp chồng nhiều thông báo', _o.stack, (v) => _o.stack = v),
          if (_o.stack) _slider('Tối đa', _o.maxStack, 2, 5, (v) => _o.maxStack = v),
        ],
      );

  Widget _nativeOptions() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('SnackBar'),
          _switch('Floating', _o.floating, (v) => _o.floating = v),
          _switch('Nút hành động', _o.withAction, (v) => _o.withAction = v),
          _slider('Hiển thị', _o.nativeSeconds, 1, 10, (v) => _o.nativeSeconds = v, unit: 's', digits: 1),
          _slider('Vào', _o.nativeEnterMs, 0, 1500, (v) => _o.nativeEnterMs = v, unit: 'ms'),
          _slider('Ra', _o.nativeExitMs, 0, 1500, (v) => _o.nativeExitMs = v, unit: 'ms'),
          const SizedBox(height: 4),
          const Text('Vuốt để đóng', style: TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          SegmentedButton<DismissDirection>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: DismissDirection.down, icon: Icon(Icons.south)),
              ButtonSegment(value: DismissDirection.horizontal, icon: Icon(Icons.swap_horiz)),
              ButtonSegment(value: DismissDirection.none, icon: Icon(Icons.block)),
            ],
            selected: {_o.dismissDirection},
            onSelectionChanged: (v) => _update(() => _o.dismissDirection = v.first),
          ),
        ],
      );

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      );

  Widget _slider(String label, double v, double min, double max, void Function(double) set,
          {String unit = '', int digits = 0}) =>
      Row(
        children: [
          SizedBox(width: 80, child: Text(label)),
          Expanded(child: Slider(value: v, min: min, max: max, onChanged: (x) => _update(() => set(x)))),
          SizedBox(width: 60, child: Text('${v.toStringAsFixed(digits)}$unit', textAlign: TextAlign.end)),
        ],
      );

  Widget _switch(String label, bool v, void Function(bool) set) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label),
        value: v,
        onChanged: (x) => _update(() => set(x)),
      );
}

// ---------------------------------------------------------------------------
// Overlay toast
// ---------------------------------------------------------------------------

class _ToastSpec {
  final Widget content;
  final bool top;
  final ToastAnim anim;
  final Curve curve;
  final Duration enter, exit, display;
  final Color progressColor;
  final bool progressBar, swipeToDismiss, tapToDismiss, holdToPause;

  _ToastSpec({
    required this.content,
    required this.top,
    required this.anim,
    required this.curve,
    required this.enter,
    required this.exit,
    required this.display,
    required this.progressColor,
    required this.progressBar,
    required this.swipeToDismiss,
    required this.tapToDismiss,
    required this.holdToPause,
  });
}

class _ToastItem {
  final Key key = UniqueKey();
  final _ToastSpec spec;
  final GlobalKey<_ToastState> state = GlobalKey();
  _ToastItem(this.spec);
}

/// Quản lý 1 OverlayEntry chứa danh sách toast. Vượt [maxVisible] thì đóng cái cũ nhất.
/// ponytail: gắn với 1 màn; dùng toàn app thì đưa vào singleton + navigatorKey.
class ToastController {
  OverlayEntry? _entry;
  final _items = ValueNotifier<List<_ToastItem>>([]);

  void show(BuildContext context, _ToastSpec spec, {int maxVisible = 3}) {
    _entry ??= OverlayEntry(builder: (_) => _ToastHost(items: _items, onRemoved: _remove));
    if (!_entry!.mounted) Overlay.of(context).insert(_entry!);
    _items.value = [..._items.value, _ToastItem(spec)];
    final alive = _items.value.where((i) => !(i.state.currentState?.closing ?? false)).toList();
    for (final old in alive.take(math.max(0, alive.length - maxVisible))) {
      old.state.currentState?.dismiss();
    }
  }

  void dismissAll() {
    for (final i in _items.value) {
      i.state.currentState?.dismiss();
    }
  }

  void _remove(_ToastItem item) {
    _items.value = _items.value.where((i) => i != item).toList();
    if (_items.value.isEmpty && (_entry?.mounted ?? false)) _entry!.remove();
  }

  void dispose() {
    if (_entry?.mounted ?? false) _entry!.remove();
    _entry?.dispose();
    _items.dispose();
  }
}

class _ToastHost extends StatelessWidget {
  final ValueNotifier<List<_ToastItem>> items;
  final ValueChanged<_ToastItem> onRemoved;

  const _ToastHost({required this.items, required this.onRemoved});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<_ToastItem>>(
      valueListenable: items,
      builder: (_, list, __) {
        Widget column(bool top) {
          final group = list.where((i) => i.spec.top == top).toList();
          // Mới nhất nằm sát mép màn hình.
          final ordered = top ? group.reversed.toList() : group;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final i in ordered) _Toast(key: i.state, item: i, onRemoved: () => onRemoved(i)),
            ],
          );
        }

        return Stack(
          children: [
            Positioned(top: 0, left: 0, right: 0, child: SafeArea(bottom: false, child: column(true))),
            Positioned(bottom: 0, left: 0, right: 0, child: SafeArea(top: false, child: column(false))),
          ],
        );
      },
    );
  }
}

class _Toast extends StatefulWidget {
  final _ToastItem item;
  final VoidCallback onRemoved;
  const _Toast({super.key, required this.item, required this.onRemoved});

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with TickerProviderStateMixin {
  _ToastSpec get s => widget.item.spec;

  late final AnimationController _anim = AnimationController(vsync: this, duration: s.enter, reverseDuration: s.exit)
    ..forward();
  late final AnimationController _life = AnimationController(vsync: this, duration: s.display)
    ..addStatusListener((st) {
      if (st == AnimationStatus.completed) dismiss();
    });
  late final Animation<double> _curved =
      CurvedAnimation(parent: _anim, curve: s.curve, reverseCurve: Curves.easeInCubic);
  bool closing = false;
  Offset? _downAt;

  @override
  void initState() {
    super.initState();
    // Bắt đầu đếm ngược khi animation vào xong.
    _anim.addStatusListener((st) {
      if (st == AnimationStatus.completed && !closing) _life.forward();
    });
  }

  Future<void> dismiss() async {
    if (closing || !mounted) return;
    closing = true;
    _life.stop();
    await _anim.reverse();
    if (mounted) widget.onRemoved();
  }

  @override
  void dispose() {
    _anim.dispose();
    _life.dispose();
    super.dispose();
  }

  Widget _transition(Widget child) {
    final dirY = s.top ? -1.0 : 1.0;
    // Fade + co chiều cao lấy từ animation tuyến tính: curve back/elastic/spring vượt [0,1].
    final fade = _anim.drive(CurveTween(curve: const Interval(0, 0.5)));
    final Widget moved = switch (s.anim) {
      ToastAnim.slide => AnimatedBuilder(
          animation: _curved,
          child: child,
          builder: (_, c) => FractionalTranslation(translation: Offset(0, dirY * 1.2 * (1 - _curved.value)), child: c),
        ),
      ToastAnim.slideSide => AnimatedBuilder(
          animation: _curved,
          child: child,
          builder: (_, c) => FractionalTranslation(translation: Offset(1.1 * (1 - _curved.value), 0), child: c),
        ),
      ToastAnim.fade => child,
      ToastAnim.scale => ScaleTransition(
          scale: _curved,
          alignment: s.top ? Alignment.topCenter : Alignment.bottomCenter,
          child: child,
        ),
      ToastAnim.flip => AnimatedBuilder(
          animation: _curved,
          child: child,
          builder: (_, c) => Transform(
            alignment: s.top ? Alignment.topCenter : Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.002)
              ..rotateX(dirY * (1 - _curved.value) * math.pi / 2),
            child: c,
          ),
        ),
    };
    return SizeTransition(
      sizeFactor: _anim.drive(CurveTween(curve: Curves.easeOutCubic)),
      axisAlignment: s.top ? 1 : -1,
      child: FadeTransition(opacity: fade, child: moved),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Listener thay GestureDetector: nút × bên trong AwesomeSnackbarContent tự gọi
        // ScaffoldMessenger.hideCurrentSnackBar (không đóng được overlay) và sẽ thắng gesture arena.
        Listener(
          onPointerDown: (e) {
            _downAt = e.position;
            if (s.holdToPause) _life.stop();
          },
          onPointerUp: (e) {
            final tap = _downAt != null && (e.position - _downAt!).distance < 8;
            if (s.tapToDismiss && tap) {
              dismiss();
            } else if (!closing && _anim.isCompleted) {
              _life.forward();
            }
          },
          onPointerCancel: (_) {
            if (!closing && _anim.isCompleted) _life.forward();
          },
          child: Material(type: MaterialType.transparency, child: s.content),
        ),
        if (s.progressBar)
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: AnimatedBuilder(
                animation: _life,
                builder: (_, __) => LinearProgressIndicator(
                  value: 1 - _life.value,
                  minHeight: 3,
                  color: s.progressColor,
                  backgroundColor: s.progressColor.withValues(alpha: 0.2),
                ),
              ),
            ),
          ),
      ],
    );
    if (s.swipeToDismiss) {
      body = Dismissible(
        key: widget.item.key,
        direction: DismissDirection.horizontal,
        onDismissed: (_) {
          closing = true;
          widget.onRemoved();
        },
        child: body,
      );
    }
    return _transition(Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: body));
  }
}
