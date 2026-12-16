import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// How a dropped tile lands on its target.
enum DropMode { swap, insert }

/// Moves the item at [from] to [to]: swaps the two, or removes and
/// re-inserts it at [to] (the rest shift). Returns a new list.
List<T> reorderItems<T>(List<T> items, int from, int to, DropMode mode) {
  final result = List<T>.of(items);
  if (from == to) return result;
  if (mode == DropMode.swap) {
    result[from] = items[to];
    result[to] = items[from];
  } else {
    result.insert(to, result.removeAt(from));
  }
  return result;
}

const _initialColors = <Color>[
  Colors.red,
  Colors.blue,
  Colors.amber,
  Colors.brown,
  Colors.deepPurple,
  Colors.teal,
];

const double _tileSize = 64;
const int _maxUndo = 20;

class _Produce {
  const _Produce(this.emoji, this.isFruit);
  final String emoji;
  final bool isFruit;
}

const _initialProduce = <_Produce>[
  _Produce('🍎', true),
  _Produce('🥕', false),
  _Produce('🍌', true),
  _Produce('🥦', false),
  _Produce('🍇', true),
  _Produce('🌽', false),
];

/// Drag & drop playground: reorder colour tiles (swap / insert, undo,
/// trash zone) and sort produce into buckets that reject wrong items.
class DragTargetScreen extends StatefulWidget {
  const DragTargetScreen({super.key});

  @override
  State<DragTargetScreen> createState() => DragTargetScreenState();
}

class DragTargetScreenState extends State<DragTargetScreen> {
  List<Color> _tiles = List.of(_initialColors);
  final List<List<Color>> _history = [];
  DropMode _mode = DropMode.swap;
  bool _longPress = false;
  bool _haptics = true;
  int? _dragging;

  List<_Produce> _pool = List.of(_initialProduce);
  final List<_Produce> _fruits = [];
  final List<_Produce> _vegetables = [];

  @visibleForTesting
  List<Color> get tiles => _tiles;

  void _haptic(Future<void> Function() feedback) {
    if (_haptics) feedback();
  }

  void _commit(List<Color> next) {
    setState(() {
      _history.add(_tiles);
      if (_history.length > _maxUndo) _history.removeAt(0);
      _tiles = next;
      // onDragEnd is skipped when the source tile unmounts (e.g. deleted).
      _dragging = null;
    });
  }

  void _drop(int from, int to) {
    _haptic(HapticFeedback.mediumImpact);
    _commit(reorderItems(_tiles, from, to, _mode));
  }

  void _delete(int index) {
    _haptic(HapticFeedback.heavyImpact);
    _commit(List.of(_tiles)..removeAt(index));
  }

  void _add() {
    final unused = Colors.primaries.where((c) => !_tiles.contains(c));
    if (unused.isEmpty) return;
    _commit([..._tiles, unused.first]);
  }

  void _undo() => setState(() => _tiles = _history.removeLast());

  void _reset() => setState(() {
        _history.clear();
        _tiles = List.of(_initialColors);
        _pool = List.of(_initialProduce);
        _fruits.clear();
        _vegetables.clear();
      });

  /// Draggable or LongPressDraggable, depending on the option.
  Widget _draggable<T extends Object>({
    required T data,
    required Widget child,
    required Widget feedback,
    required Widget placeholder,
    VoidCallback? onStarted,
    VoidCallback? onEnded,
  }) {
    final lifted = Material(
      color: Colors.transparent,
      child: Transform.rotate(
        angle: 0.06,
        child: Transform.scale(scale: 1.1, child: feedback),
      ),
    );
    void started() {
      _haptic(HapticFeedback.selectionClick);
      onStarted?.call();
    }

    void ended(DraggableDetails _) => onEnded?.call();
    return _longPress
        ? LongPressDraggable<T>(
            data: data,
            feedback: lifted,
            childWhenDragging: placeholder,
            onDragStarted: started,
            onDragEnd: ended,
            child: child,
          )
        : Draggable<T>(
            data: data,
            feedback: lifted,
            childWhenDragging: placeholder,
            onDragStarted: started,
            onDragEnd: ended,
            child: child,
          );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Drag Target'),
        actions: [
          IconButton(
            tooltip: 'Hoàn tác',
            icon: const Icon(Icons.undo),
            onPressed: _history.isEmpty ? null : _undo,
          ),
          IconButton(
            tooltip: 'Đặt lại',
            icon: const Icon(Icons.refresh),
            onPressed: _reset,
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              _options(scheme),
              const SizedBox(height: 16),
              _sectionTitle('Sắp xếp màu',
                  'Kéo thả lên ô khác. Kéo xuống thùng rác để xoá.'),
              _tileGrid(scheme),
              const SizedBox(height: 28),
              _sectionTitle('Phân loại',
                  'Giỏ chỉ nhận đúng loại — sai loại viền đỏ và bị trả về.'),
              _sorting(scheme),
            ],
          ),
          _trash(scheme),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String hint) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Text(hint, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );

  Widget _options(ColorScheme scheme) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<DropMode>(
                segments: const [
                  ButtonSegment(
                      value: DropMode.swap,
                      label: Text('Đổi chỗ'),
                      icon: Icon(Icons.swap_horiz)),
                  ButtonSegment(
                      value: DropMode.insert,
                      label: Text('Chèn'),
                      icon: Icon(Icons.low_priority)),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Nhấn giữ để kéo'),
                subtitle: const Text('Tránh tranh chấp với cuộn trang'),
                value: _longPress,
                onChanged: (v) => setState(() => _longPress = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Rung phản hồi'),
                value: _haptics,
                onChanged: (v) => setState(() => _haptics = v),
              ),
            ],
          ),
        ),
      );

  Widget _tileGrid(ColorScheme scheme) {
    if (_tiles.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('Hết ô — bấm Đặt lại hoặc Thêm')),
      );
    }
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (var i = 0; i < _tiles.length; i++) _tile(i, scheme),
        _addButton(scheme),
      ],
    );
  }

  Widget _tile(int index, ColorScheme scheme) {
    final color = _tiles[index];
    return _draggable<int>(
      data: index,
      onStarted: () => setState(() => _dragging = index),
      onEnded: () => setState(() => _dragging = null),
      feedback: _box(color, elevated: true),
      placeholder: Container(
        key: ValueKey('placeholder-$index'),
        width: _tileSize,
        height: _tileSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: scheme.outlineVariant, width: 2),
        ),
      ),
      child: DragTarget<int>(
        onWillAcceptWithDetails: (d) {
          if (d.data == index) return false;
          _haptic(HapticFeedback.lightImpact);
          return true;
        },
        onAcceptWithDetails: (d) => _drop(d.data, index),
        builder: (context, candidates, _) {
          final hovering = candidates.isNotEmpty;
          return AnimatedScale(
            key: ValueKey('tile-$index'),
            scale: hovering ? 1.12 : 1,
            duration: const Duration(milliseconds: 150),
            child: _box(color, outline: hovering ? scheme.primary : null),
          );
        },
      ),
    );
  }

  Widget _box(Color color, {Color? outline, bool elevated = false}) =>
      Container(
        width: _tileSize,
        height: _tileSize,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          border: outline == null ? null : Border.all(color: outline, width: 3),
          boxShadow: elevated
              ? const [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 12,
                      offset: Offset(0, 6))
                ]
              : null,
        ),
      );

  Widget _addButton(ColorScheme scheme) => SizedBox(
        width: _tileSize,
        height: _tileSize,
        child: IconButton.outlined(
          tooltip: 'Thêm ô',
          icon: const Icon(Icons.add),
          onPressed: _add,
        ),
      );

  Widget _trash(ColorScheme scheme) => Positioned(
        left: 0,
        right: 0,
        bottom: 24,
        child: IgnorePointer(
          ignoring: _dragging == null,
          child: AnimatedSlide(
            offset: _dragging == null ? const Offset(0, 2) : Offset.zero,
            duration: const Duration(milliseconds: 200),
            child: Center(
              child: DragTarget<int>(
                key: const ValueKey('trash'),
                onAcceptWithDetails: (d) => _delete(d.data),
                builder: (context, candidates, _) {
                  final hot = candidates.isNotEmpty;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: EdgeInsets.all(hot ? 22 : 16),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hot ? scheme.error : scheme.errorContainer,
                    ),
                    child: Icon(Icons.delete_outline,
                        color: hot ? scheme.onError : scheme.onErrorContainer),
                  );
                },
              ),
            ),
          ),
        ),
      );

  Widget _sorting(ColorScheme scheme) => Column(
        children: [
          SizedBox(
            height: 56,
            child: _pool.isEmpty
                ? const Center(child: Text('Đã phân loại xong 🎉'))
                : Wrap(
                    spacing: 8,
                    children: [
                      for (final item in _pool)
                        _draggable<_Produce>(
                          data: item,
                          feedback: _chip(item.emoji),
                          placeholder:
                              Opacity(opacity: 0.3, child: _chip(item.emoji)),
                          child: _chip(item.emoji,
                              key: ValueKey('produce-${item.emoji}')),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _bucket('Trái cây', true, _fruits, scheme)),
              const SizedBox(width: 12),
              Expanded(child: _bucket('Rau củ', false, _vegetables, scheme)),
            ],
          ),
        ],
      );

  Widget _chip(String emoji, {Key? key}) => Container(
        key: key,
        padding: const EdgeInsets.all(8),
        child: Text(emoji, style: const TextStyle(fontSize: 30)),
      );

  Widget _bucket(
      String label, bool fruit, List<_Produce> items, ColorScheme scheme) {
    return DragTarget<_Produce>(
      key: ValueKey('bucket-$label'),
      onWillAcceptWithDetails: (d) => d.data.isFruit == fruit,
      onAcceptWithDetails: (d) {
        _haptic(HapticFeedback.mediumImpact);
        setState(() {
          _pool = List.of(_pool)..remove(d.data);
          items.add(d.data);
        });
      },
      builder: (context, accepted, rejected) {
        final border = rejected.isNotEmpty
            ? scheme.error
            : accepted.isNotEmpty
                ? Colors.green
                : scheme.outlineVariant;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 120),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 2),
            color: rejected.isNotEmpty
                ? scheme.errorContainer.withValues(alpha: 0.4)
                : null,
          ),
          child: Column(
            children: [
              Text('$label (${items.length})',
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(children: [
                for (final p in items)
                  Text(p.emoji, style: const TextStyle(fontSize: 26))
              ]),
            ],
          ),
        );
      },
    );
  }
}
