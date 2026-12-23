import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

/// Colors that ColorScheme has no slot for. They animate along when the theme changes.
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({required this.success, required this.warning});

  static const light = StatusColors(success: Color(0xFF15803D), warning: Color(0xFFB45309));
  static const dark = StatusColors(success: Color(0xFF4ADE80), warning: Color(0xFFFBBF24));

  final Color success;
  final Color warning;

  @override
  StatusColors copyWith({Color? success, Color? warning}) =>
      StatusColors(success: success ?? this.success, warning: warning ?? this.warning);

  @override
  StatusColors lerp(StatusColors? other, double t) => other == null
      ? this
      : StatusColors(
          success: Color.lerp(success, other.success, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
        );
}

/// Widgets of the framework that no other demo shows.
class ModernWidgetsScreen extends StatefulWidget {
  const ModernWidgetsScreen({super.key});

  @override
  State<ModernWidgetsScreen> createState() => _ModernWidgetsScreenState();
}

class _ModernWidgetsScreenState extends State<ModernWidgetsScreen> {
  static const _cities = ['Cần Thơ', 'Đà Lạt', 'Đà Nẵng', 'Hà Nội', 'Hải Phòng', 'Huế', 'Vũng Tàu'];
  static const _colors = [Colors.indigo, Colors.teal, Colors.deepOrange, Colors.pink, Colors.green];

  final _tasks = ['Thiết kế', 'Lập trình', 'Kiểm thử', 'Phát hành'];
  final _tip = OverlayPortalController();
  final _tipAnchor = LayerLink();
  bool _isDark = false;

  @override
  Widget build(BuildContext context) => AnimatedTheme(
        data: ThemeData(
          brightness: _isDark ? Brightness.dark : Brightness.light,
          extensions: [_isDark ? StatusColors.dark : StatusColors.light],
        ),
        child: Builder(builder: _page),
      );

  Widget _section(BuildContext context, String title, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );

  Widget _page(BuildContext context) {
    final status = Theme.of(context).extension<StatusColors>()!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Widget hiện đại'),
        actions: [
          IconButton(
            tooltip: 'Đổi sáng/tối',
            onPressed: () => setState(() => _isDark = !_isDark),
            icon: Icon(_isDark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            context,
            'ThemeExtension',
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.check_circle, color: status.success),
                Text('Thành công', style: TextStyle(color: status.success)),
                Icon(Icons.warning, color: status.warning),
                Text('Cảnh báo', style: TextStyle(color: status.warning)),
              ],
            ),
          ),
          _section(
            context,
            'CarouselView',
            SizedBox(
              height: 140,
              child: CarouselView(
                itemExtent: 220,
                itemSnapping: true,
                children: [
                  for (final (i, color) in _colors.indexed)
                    ColoredBox(
                      color: color,
                      child: Center(
                        child: Text('${i + 1}',
                            style: const TextStyle(color: Colors.white, fontSize: 32)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          _section(
            context,
            'Container transform',
            OpenContainer(
              closedColor: Theme.of(context).colorScheme.surfaceContainerHigh,
              openColor: Theme.of(context).colorScheme.surface,
              closedBuilder: (_, __) => const ListTile(
                leading: Icon(Icons.landscape),
                title: Text('Chạm để mở rộng thành trang'),
              ),
              openBuilder: (_, close) => Scaffold(
                appBar: AppBar(leading: CloseButton(onPressed: close), title: const Text('Chi tiết')),
                body: const Center(child: Icon(Icons.landscape, size: 160)),
              ),
            ),
          ),
          _section(
            context,
            'Autocomplete',
            Autocomplete<String>(
              optionsBuilder: (value) => value.text.isEmpty
                  ? const <String>[]
                  : _cities.where((c) => c.toLowerCase().contains(value.text.toLowerCase())),
              fieldViewBuilder: (_, controller, focus, onSubmitted) => TextField(
                controller: controller,
                focusNode: focus,
                onSubmitted: (_) => onSubmitted(),
                decoration: const InputDecoration(hintText: 'Gõ tên thành phố, ví dụ "đà"'),
              ),
            ),
          ),
          _section(
            context,
            'ReorderableListView (giữ và kéo)',
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              onReorder: (from, to) => setState(() {
                final task = _tasks.removeAt(from);
                _tasks.insert(to > from ? to - 1 : to, task);
              }),
              children: [
                for (final task in _tasks)
                  ListTile(
                    key: ValueKey(task),
                    title: Text(task),
                    trailing: const Icon(Icons.drag_handle),
                  ),
              ],
            ),
          ),
          _section(
            context,
            'OverlayPortal',
            CompositedTransformTarget(
              link: _tipAnchor,
              child: OverlayPortal(
                controller: _tip,
                overlayChildBuilder: (_) => Align(
                  alignment: Alignment.topLeft,
                  child: CompositedTransformFollower(
                    link: _tipAnchor,
                    targetAnchor: Alignment.topLeft,
                    followerAnchor: Alignment.bottomLeft,
                    child: const Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Nổi trên mọi thứ, nhưng vẫn theo theme của trang'),
                      ),
                    ),
                  ),
                ),
                child: OutlinedButton(onPressed: _tip.toggle, child: const Text('Bật/tắt chú thích')),
              ),
            ),
          ),
          _section(
            context,
            'SelectionArea',
            const SelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Giữ vào đoạn này để chọn chữ.'),
                  Text('Kéo tiếp xuống đây: vùng chọn đi qua nhiều Text.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
