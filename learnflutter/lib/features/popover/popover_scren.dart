import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/animations/curve_picker.dart';
import 'package:popover/popover.dart';

/// Kiểu animation mở popover — map sang `popoverTransitionBuilder` của package popover.
enum PopAnim { fade, scale, slide, elastic, flip, blurZoom }

extension on PopAnim {
  String get label => switch (this) {
        PopAnim.fade => 'Fade',
        PopAnim.scale => 'Scale',
        PopAnim.slide => 'Slide',
        PopAnim.elastic => 'Elastic',
        PopAnim.flip => 'Flip 3D',
        PopAnim.blurZoom => 'Zoom + Fade',
      };
}

/// Nội dung hiển thị trong popover.
enum PopBody { menu, colors, form }

/// Toàn bộ option của popover, gom 1 chỗ để panel chỉnh và nút mở dùng chung.
class PopoverOptions {
  PopoverDirection direction = PopoverDirection.bottom;
  PopAnim anim = PopAnim.scale;
  final curve = CurveSettings();
  double durationMs = 350;
  double arrowWidth = 24;
  double arrowHeight = 12;
  double radius = 12;
  double width = 240;
  double contentOffset = 0;
  bool barrierDismissible = true;
  bool dimBarrier = true;
  bool shadow = true;
  bool staggerItems = true;
  Color background = Colors.white;
  PopBody body = PopBody.menu;
}

class PopoverExample extends StatefulWidget {
  const PopoverExample({super.key});

  @override
  State<PopoverExample> createState() => _PopoverExampleState();
}

class _PopoverExampleState extends State<PopoverExample> {
  final _o = PopoverOptions();
  String? _lastResult;

  void _update(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Popover nâng cao')),
      body: SafeArea(
        child: Column(
          children: [
            // Lưới nút 3x3 ở các góc/cạnh để thấy popover tự canh vị trí + mũi tên.
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var r = 0; r < 3; r++)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var c = 0; c < 3; c++)
                            PopoverButton(
                              label: '${'TCB'[r]}${'LCR'[c]}',
                              options: _o,
                              onResult: (v) => setState(() => _lastResult = v),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, a) =>
                  SizeTransition(sizeFactor: a, child: FadeTransition(opacity: a, child: child)),
              child: _lastResult == null
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(_lastResult),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Chip(avatar: const Icon(Icons.check, size: 16), label: Text('Đã chọn: $_lastResult')),
                    ),
            ),
            const Divider(height: 1),
            Expanded(flex: 5, child: _OptionsPanel(o: _o, onChanged: _update)),
          ],
        ),
      ),
    );
  }
}

/// Nút mở popover với options hiện tại. Trả kết quả chọn qua [onResult].
class PopoverButton extends StatefulWidget {
  final String label;
  final PopoverOptions options;
  final ValueChanged<String> onResult;

  const PopoverButton({super.key, required this.label, required this.options, required this.onResult});

  @override
  State<PopoverButton> createState() => _PopoverButtonState();
}

class _PopoverButtonState extends State<PopoverButton> {
  bool _open = false;

  Future<void> _show() async {
    final o = widget.options;
    final curve = o.curve.curve;
    // Child của transitionBuilder là Stack toàn màn hình -> tính gốc animation theo vị trí nút trên màn.
    final box = context.findRenderObject()! as RenderBox;
    final screen = MediaQuery.sizeOf(context);
    final anchor = box.localToGlobal(box.size.center(Offset.zero));
    final origin = Alignment(anchor.dx / screen.width * 2 - 1, anchor.dy / screen.height * 2 - 1);
    setState(() => _open = true);
    final result = await showPopover<String>(
      context: context,
      direction: o.direction,
      transition: PopoverTransition.other, // tắt scale mặc định của package, tránh scale 2 lần
      width: o.width,
      constraints: const BoxConstraints(maxHeight: 320),
      radius: o.radius,
      arrowWidth: o.arrowWidth,
      arrowHeight: o.arrowHeight,
      contentDyOffset: _isVertical(o.direction) ? o.contentOffset : 0,
      contentDxOffset: _isVertical(o.direction) ? 0 : o.contentOffset,
      backgroundColor: o.background,
      barrierDismissible: o.barrierDismissible,
      barrierColor: o.dimBarrier ? const Color(0x66000000) : Colors.transparent,
      shadow: o.shadow ? const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))] : const [],
      transitionDuration: Duration(milliseconds: o.durationMs.round()),
      popoverTransitionBuilder: (animation, child) => _transition(
        o,
        origin,
        animation,
        CurvedAnimation(parent: animation, curve: curve, reverseCurve: Curves.easeIn),
        child,
      ),
      bodyBuilder: (_) => _PopoverBody(options: o),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (result != null) widget.onResult(result);
  }

  static bool _isVertical(PopoverDirection d) => d == PopoverDirection.top || d == PopoverDirection.bottom;

  /// Hướng popover mọc ra khỏi nút (đơn vị: 1 = 1 bước dịch).
  static Offset _dir(PopoverDirection d) => switch (d) {
        PopoverDirection.bottom => const Offset(0, 1),
        PopoverDirection.top => const Offset(0, -1),
        PopoverDirection.left => const Offset(-1, 0),
        PopoverDirection.right => const Offset(1, 0),
      };

  /// [raw] = animation tuyến tính 0→1 của route; [a] = đã qua curve (có thể vượt [0,1]).
  static Widget _transition(
      PopoverOptions o, Alignment origin, Animation<double> raw, Animation<double> a, Widget child) {
    final dir = _dir(o.direction);
    // Fade lấy từ raw: curve back/elastic/spring cho giá trị ngoài [0,1], đưa vào Interval sẽ assert.
    final fade = raw.drive(CurveTween(curve: const Interval(0, 0.6, curve: Curves.easeOut)));
    switch (o.anim) {
      case PopAnim.fade:
        return FadeTransition(opacity: fade, child: child);
      case PopAnim.scale:
        return FadeTransition(opacity: fade, child: ScaleTransition(scale: a, alignment: origin, child: child));
      case PopAnim.slide:
        // Trượt 24px theo hướng mở.
        return FadeTransition(
          opacity: fade,
          child: AnimatedBuilder(
            animation: a,
            child: child,
            builder: (_, c) => Transform.translate(offset: -dir * 24 * (1 - a.value), child: c),
          ),
        );
      case PopAnim.elastic:
        return FadeTransition(
          opacity: fade,
          child: ScaleTransition(
            alignment: origin,
            scale: raw.drive(CurveTween(curve: Curves.elasticOut)),
            child: child,
          ),
        );
      case PopAnim.flip:
        return AnimatedBuilder(
          animation: a,
          child: child,
          builder: (_, c) {
            final t = 1 - a.value;
            final angle = t * math.pi / 2;
            final m = Matrix4.identity()..setEntry(3, 2, 0.0015);
            _isVertical(o.direction)
                ? m.rotateX(origin.y < 0 ? -angle : angle)
                : m.rotateY(origin.x < 0 ? angle : -angle);
            return Opacity(
              opacity: a.value.clamp(0.0, 1.0),
              child: Transform(alignment: origin, transform: m, child: c),
            );
          },
        );
      case PopAnim.blurZoom:
        return FadeTransition(
          opacity: fade,
          child: ScaleTransition(alignment: origin, scale: a.drive(Tween(begin: 1.25, end: 1.0)), child: child),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: _open ? 0.92 : 1,
      duration: const Duration(milliseconds: 150),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 76,
        height: 40,
        decoration: BoxDecoration(
          color: _open ? scheme.primary : Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5)],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _show,
            child: Center(
              child: Text(
                widget.label,
                style: TextStyle(fontWeight: FontWeight.w600, color: _open ? scheme.onPrimary : Colors.black87),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nội dung popover. Item vào lần lượt (stagger) bằng 1 controller + Interval.
class _PopoverBody extends StatefulWidget {
  final PopoverOptions options;
  const _PopoverBody({required this.options});

  @override
  State<_PopoverBody> createState() => _PopoverBodyState();
}

class _PopoverBodyState extends State<_PopoverBody> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.options.staggerItems ? 600 : 1),
  )..forward();

  final _nameController = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Widget _stagger(int i, int total, Widget child) {
    final start = (i / (total + 2)).clamp(0.0, 1.0);
    final a =
        CurvedAnimation(parent: _c, curve: Interval(start, (start + 0.4).clamp(0.0, 1.0), curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: a,
      child: SlideTransition(position: a.drive(Tween(begin: const Offset(0, 0.3), end: Offset.zero)), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.options.background.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;
    return DefaultTextStyle.merge(
      style: TextStyle(color: fg),
      child: IconTheme.merge(
        data: IconThemeData(color: fg),
        child: switch (widget.options.body) {
          PopBody.menu => _menu(context),
          PopBody.colors => _colors(context),
          PopBody.form => _form(context),
        },
      ),
    );
  }

  Widget _menu(BuildContext context) {
    final items = [
      (Icons.edit_outlined, 'Sửa'),
      (Icons.copy_outlined, 'Nhân bản'),
      (Icons.share_outlined, 'Chia sẻ'),
      (Icons.archive_outlined, 'Lưu trữ'),
      (Icons.delete_outline, 'Xoá'),
    ];
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 6),
      children: [
        for (var i = 0; i < items.length; i++)
          _stagger(
            i,
            items.length + 1,
            ListTile(
              dense: true,
              leading: Icon(items[i].$1, color: i == items.length - 1 ? Colors.red : null),
              title: Text(items[i].$2, style: TextStyle(color: i == items.length - 1 ? Colors.red : null)),
              onTap: () => Navigator.pop(context, items[i].$2),
            ),
          ),
        _stagger(
          items.length,
          items.length + 1,
          ListTile(
            dense: true,
            leading: const Icon(Icons.open_in_new),
            title: const Text('Mở màn mới'),
            onTap: () => Navigator.of(context)
              ..pop()
              ..push(MaterialPageRoute<void>(builder: (_) => const SecondRoute())),
          ),
        ),
      ],
    );
  }

  Widget _colors(BuildContext context) {
    const colors = Colors.primaries;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < colors.length; i++)
            _stagger(
              i,
              colors.length,
              GestureDetector(
                onTap: () =>
                    Navigator.pop(context, '#${colors[i].toARGB32().toRadixString(16).substring(2).toUpperCase()}'),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: colors[i], shape: BoxShape.circle),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _form(BuildContext context) {
    final controller = _nameController;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stagger(0, 3, const Text('Đổi tên', style: TextStyle(fontWeight: FontWeight.w600))),
          const SizedBox(height: 8),
          _stagger(
            1,
            3,
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), hintText: 'Tên mới'),
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
          ),
          const SizedBox(height: 8),
          _stagger(
            2,
            3,
            FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Lưu')),
          ),
        ],
      ),
    );
  }
}

/// Panel chỉnh option — mọi thay đổi áp dụng ngay cho lần mở popover tiếp theo.
class _OptionsPanel extends StatelessWidget {
  final PopoverOptions o;
  final void Function(VoidCallback) onChanged;

  const _OptionsPanel({required this.o, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _label('Hướng'),
        SegmentedButton<PopoverDirection>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: PopoverDirection.top, icon: Icon(Icons.north)),
            ButtonSegment(value: PopoverDirection.bottom, icon: Icon(Icons.south)),
            ButtonSegment(value: PopoverDirection.left, icon: Icon(Icons.west)),
            ButtonSegment(value: PopoverDirection.right, icon: Icon(Icons.east)),
          ],
          selected: {o.direction},
          onSelectionChanged: (v) => onChanged(() => o.direction = v.first),
        ),
        _label('Animation'),
        Wrap(
          spacing: 8,
          children: [
            for (final a in PopAnim.values)
              ChoiceChip(label: Text(a.label), selected: o.anim == a, onSelected: (_) => onChanged(() => o.anim = a)),
          ],
        ),
        _label('Curve'),
        CurvePicker(settings: o.curve, durationMs: o.durationMs, onChanged: onChanged),
        if (o.anim == PopAnim.elastic)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Animation Elastic dùng curve riêng — curve chỉ áp cho các kiểu khác.',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ),
        _slider('Thời gian', o.durationMs, 100, 1500, (v) => o.durationMs = v, unit: 'ms'),
        _label('Nội dung'),
        SegmentedButton<PopBody>(
          segments: const [
            ButtonSegment(value: PopBody.menu, label: Text('Menu'), icon: Icon(Icons.list)),
            ButtonSegment(value: PopBody.colors, label: Text('Màu'), icon: Icon(Icons.palette_outlined)),
            ButtonSegment(value: PopBody.form, label: Text('Form'), icon: Icon(Icons.edit_note)),
          ],
          selected: {o.body},
          onSelectionChanged: (v) => onChanged(() => o.body = v.first),
        ),
        _label('Màu nền'),
        Wrap(
          spacing: 10,
          children: [
            for (final c in [Colors.white, const Color(0xFF1F2937), Colors.amber.shade100, Colors.indigo, Colors.teal])
              GestureDetector(
                onTap: () => onChanged(() => o.background = c),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: o.background == c ? Theme.of(context).colorScheme.primary : Colors.black12,
                      width: o.background == c ? 3 : 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
        _slider('Chiều rộng', o.width, 160, 340, (v) => o.width = v),
        _slider('Bo góc', o.radius, 0, 28, (v) => o.radius = v),
        _slider('Mũi tên rộng', o.arrowWidth, 0, 40, (v) => o.arrowWidth = v),
        _slider('Mũi tên cao', o.arrowHeight, 0, 24, (v) => o.arrowHeight = v),
        _slider('Lệch nội dung', o.contentOffset, -40, 40, (v) => o.contentOffset = v),
        _switch('Chạm ngoài để đóng', o.barrierDismissible, (v) => o.barrierDismissible = v),
        _switch('Làm tối nền', o.dimBarrier, (v) => o.dimBarrier = v),
        _switch('Đổ bóng', o.shadow, (v) => o.shadow = v),
        _switch('Item hiện lần lượt (stagger)', o.staggerItems, (v) => o.staggerItems = v),
      ],
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  Widget _slider(String label, double v, double min, double max, void Function(double) set,
          {String unit = '', int digits = 0}) =>
      Row(
        children: [
          SizedBox(width: 110, child: Text(label)),
          Expanded(child: Slider(value: v, min: min, max: max, onChanged: (x) => onChanged(() => set(x)))),
          SizedBox(width: 56, child: Text('${v.toStringAsFixed(digits)}$unit', textAlign: TextAlign.end)),
        ],
      );

  Widget _switch(String label, bool v, void Function(bool) set) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label),
        value: v,
        onChanged: (x) => onChanged(() => set(x)),
      );
}

class SecondRoute extends StatelessWidget {
  const SecondRoute({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Second Route'), automaticallyImplyLeading: false),
      body: Center(
        child: ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
      ),
    );
  }
}
