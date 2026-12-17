import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

Color _tint(num hue, [double lightness = 0.5]) =>
    HSLColor.fromAHSL(1, hue % 360.0, 0.6, lightness).toColor();

const _whiteTitle = TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800);

/// Lists inside vertical pages. One drag scrolls the list to its end and then goes on turning
/// the page, without lifting the finger, and the same way back.
class HandoverDemo extends StatefulWidget {
  const HandoverDemo({super.key});

  @override
  State<HandoverDemo> createState() => _HandoverDemoState();
}

class _HandoverDemoState extends State<HandoverDemo> {
  static const _chapters = ['Khởi hành', 'Giữa đường', 'Bão tới', 'Cập bến'];

  /// Neither the pages nor the lists listen to fingers themselves: the drag is dealt out here.
  static const _physics = NeverScrollableScrollPhysics(parent: ClampingScrollPhysics());

  final _pages = PageController();
  final _lists = [for (final _ in _chapters) ScrollController()];

  ScrollPosition? _target;
  Drag? _drag;

  /// The page the current drag started on.
  int _base = 0;

  ScrollPosition get _list => _lists[_base].position;

  @override
  void dispose() {
    _drag?.cancel();
    _pages.dispose();
    for (final list in _lists) {
      list.dispose();
    }
    super.dispose();
  }

  void _onDown(DragDownDetails details) {
    final list = _lists[_pages.page!.round()];
    if (list.position.isScrollingNotifier.value) list.jumpTo(list.offset);
  }

  void _onStart(DragStartDetails details) => _base = _pages.page!.round();

  void _onUpdate(DragUpdateDetails details) {
    var delta = -details.delta.dy;
    // How far the pages are from resting on the current one.
    final home = _base * _pages.position.viewportDimension - _pages.offset;
    if (home.abs() > 0.5) {
      final isReturning = home.sign == delta.sign;
      if (!isReturning || delta.abs() <= home.abs()) return _move(_pages.position, delta, details);
      _move(_pages.position, home, details);
      delta -= home;
    }
    final canListMove = delta > 0 ? _list.extentAfter > 0 : _list.extentBefore > 0;
    _move(canListMove ? _list : _pages.position, delta, details);
  }

  void _move(ScrollPosition target, double delta, DragUpdateDetails details) {
    if (delta == 0) return;
    if (_target != target || _drag == null) {
      _drag?.cancel();
      _target = target;
      _drag = target.drag(
        DragStartDetails(globalPosition: details.globalPosition),
        () => _drag = null,
      );
    }
    _drag?.update(
      DragUpdateDetails(
        globalPosition: details.globalPosition,
        sourceTimeStamp: details.sourceTimeStamp,
        delta: Offset(0, -delta),
        primaryDelta: -delta,
      ),
    );
  }

  void _onEnd(DragEndDetails details) => _drag?.end(details);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Chuyền tay')),
        body: GestureDetector(
          onVerticalDragDown: _onDown,
          onVerticalDragStart: _onStart,
          onVerticalDragUpdate: _onUpdate,
          onVerticalDragEnd: _onEnd,
          onVerticalDragCancel: () => _drag?.cancel(),
          child: PageView.builder(
            controller: _pages,
            scrollDirection: Axis.vertical,
            physics: _physics,
            itemCount: _chapters.length,
            itemBuilder: (context, page) => ColoredBox(
              color: _tint(page * 80 + 200, 0.3),
              child: ListView.builder(
                key: PageStorageKey(page),
                controller: _lists[page],
                physics: _physics,
                padding: const EdgeInsets.symmetric(vertical: 24),
                itemCount: 20,
                itemBuilder: (_, index) => index == 0
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text('Chương ${page + 1}: ${_chapters[page]}', style: _whiteTitle),
                      )
                    : Container(
                        height: 60,
                        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('Đoạn $index', style: const TextStyle(color: Colors.white)),
                      ),
              ),
            ),
          ),
        ),
      );
}

/// Two columns on one drag, going opposite ways.
class OppositeColumnsDemo extends StatefulWidget {
  const OppositeColumnsDemo({super.key});

  @override
  State<OppositeColumnsDemo> createState() => _OppositeColumnsDemoState();
}

class _OppositeColumnsDemoState extends State<OppositeColumnsDemo> {
  final _left = ScrollController();
  final _right = ScrollController();
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _left.addListener(() => _sync(_left, _right));
    _right.addListener(() => _sync(_right, _left));
  }

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  /// The right list is laid out from the bottom, so equal offsets move it the other way.
  void _sync(ScrollController from, ScrollController to) {
    if (_isSyncing) return;
    _isSyncing = true;
    to.jumpTo(from.offset.clamp(to.position.minScrollExtent, to.position.maxScrollExtent));
    _isSyncing = false;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Hai cột ngược chiều')),
        body: Row(
          children: [
            for (final (controller, hue) in [(_left, 20), (_right, 200)])
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  reverse: controller == _right,
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.all(6),
                  itemCount: 24,
                  itemExtent: 190,
                  itemBuilder: (_, index) => Container(
                    margin: const EdgeInsets.all(6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _tint(hue + index * 7),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text('${index + 1}', style: _whiteTitle),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// A table that scrolls both ways while its first row and first column stay in view.
class FrozenTableDemo extends StatefulWidget {
  const FrozenTableDemo({super.key});

  @override
  State<FrozenTableDemo> createState() => _FrozenTableDemoState();
}

class _FrozenTableDemoState extends State<FrozenTableDemo> {
  static const double _rowHeight = 52;
  static const double _nameWidth = 104;
  static const double _cellWidth = 92;
  static const int _columns = 12;
  static const int _rows = 40;

  final _sideways = ScrollController();

  @override
  void dispose() {
    _sideways.dispose();
    super.dispose();
  }

  Widget _cell(String text, {double width = _cellWidth, Color? color, bool isBold = false}) =>
      Container(
        width: width,
        height: _rowHeight,
        alignment: Alignment.center,
        color: color,
        child: Text(text, style: TextStyle(fontWeight: isBold ? FontWeight.w700 : null)),
      );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final months = Row(
      children: [
        for (var i = 1; i <= _columns; i++) _cell('Tháng $i', isBold: true),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Bảng ghim hai chiều')),
      body: CustomScrollView(
        slivers: [
          PinnedHeaderSliver(
            child: Material(
              color: colors.primaryContainer,
              elevation: 2,
              child: Row(
                children: [
                  _cell('Cửa hàng', width: _nameWidth, isBold: true),
                  Expanded(
                    child: ClipRect(
                      child: SizedBox(
                        height: _rowHeight,
                        child: OverflowBox(
                          alignment: Alignment.centerLeft,
                          maxWidth: _cellWidth * _columns,
                          child: AnimatedBuilder(
                            animation: _sideways,
                            builder: (_, child) => Transform.translate(
                              offset: Offset(_sideways.hasClients ? -_sideways.offset : 0, 0),
                              child: child,
                            ),
                            child: months,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Row(
              children: [
                Column(
                  children: [
                    for (var row = 1; row <= _rows; row++)
                      _cell(
                        'Số $row',
                        width: _nameWidth,
                        color: colors.secondaryContainer,
                        isBold: true,
                      ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _sideways,
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      children: [
                        for (var row = 1; row <= _rows; row++)
                          Row(
                            children: [
                              for (var column = 1; column <= _columns; column++)
                                _cell(
                                  '${(row * 37 + column * 61) % 90 + 10} tr',
                                  color: row.isEven ? colors.surfaceContainerHighest : null,
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
        ],
      ),
    );
  }
}

/// One drag first raises the sheet and then scrolls the list in it, while the page behind
/// steps back.
class SheetDemo extends StatefulWidget {
  const SheetDemo({super.key});

  @override
  State<SheetDemo> createState() => _SheetDemoState();
}

class _SheetDemoState extends State<SheetDemo> {
  static const double _low = 0.3;
  static const double _high = 0.94;

  final _raised = ValueNotifier<double>(0);

  @override
  void dispose() {
    _raised.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: NotificationListener<DraggableScrollableNotification>(
          onNotification: (notification) {
            _raised.value = ((notification.extent - _low) / (_high - _low)).clamp(0.0, 1.0);
            return false;
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: ValueListenableBuilder(
                  valueListenable: _raised,
                  builder: (_, raised, child) => Transform.scale(
                    alignment: Alignment.topCenter,
                    scale: 1 - raised * 0.12,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(raised * 36),
                      child: ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          Colors.black.withValues(alpha: raised * 0.5),
                          BlendMode.srcATop,
                        ),
                        child: child,
                      ),
                    ),
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF22C55E), Color(0xFF0369A1)],
                      ),
                    ),
                    child: Align(
                      alignment: Alignment(0, -0.35),
                      child: Icon(Icons.travel_explore_rounded, size: 220, color: Colors.white38),
                    ),
                  ),
                ),
              ),
              DraggableScrollableSheet(
                initialChildSize: _low,
                minChildSize: _low,
                maxChildSize: _high,
                snap: true,
                snapSizes: const [0.6],
                builder: (context, controller) => Material(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  clipBehavior: Clip.antiAlias,
                  child: ListView.builder(
                    controller: controller,
                    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
                    itemCount: 41,
                    itemBuilder: (_, index) => index == 0
                        ? Center(
                            child: Container(
                              width: 44,
                              height: 5,
                              margin: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.outlineVariant,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          )
                        : ListTile(
                            leading: Icon(Icons.place_rounded, color: _tint(index * 9)),
                            title: Text('Địa điểm $index'),
                          ),
                  ),
                ),
              ),
              const SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: BackButton(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
}
