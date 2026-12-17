import 'package:flutter/material.dart';

/// What a header needs to draw itself at one moment of the scroll.
class HeaderFrame {
  const HeaderFrame({
    required this.size,
    required this.collapse,
    required this.pull,
    required this.top,
  });

  static const double toolbarHeight = 56;

  /// Space to fill, including [pull].
  final Size size;

  /// 0 = fully open, 1 = only the toolbar is left.
  final double collapse;

  /// How far the list has been pulled down past its start.
  final double pull;

  /// Height of the status bar.
  final double top;

  double get toolbarCenter => top + toolbarHeight / 2;
}

typedef HeaderBuilder = Widget Function(HeaderFrame frame);

/// Tabs of lists below one shared header, which shrinks first when scrolling down and grows
/// along when the list is pulled past its start.
class NestedHeaderView extends StatefulWidget {
  const NestedHeaderView({super.key, required this.builder});

  final HeaderBuilder builder;

  @override
  State<NestedHeaderView> createState() => _NestedHeaderViewState();
}

class _NestedHeaderViewState extends State<NestedHeaderView> {
  static const _tabs = ['Mới nhất', 'Phổ biến', 'Đã lưu'];

  final _pull = ValueNotifier<double>(0);

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  /// [NestedScrollView] gives the pull past the start to the inner list, not to the header.
  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis == Axis.vertical) {
      _pull.value = (metrics.minScrollExtent - metrics.pixels).clamp(0.0, double.infinity);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: DefaultTabController(
          length: _tabs.length,
          child: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverOverlapAbsorber(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                sliver: SliverPersistentHeader(
                  pinned: true,
                  delegate: _HeaderDelegate(
                    top: MediaQuery.paddingOf(context).top,
                    pull: _pull,
                    builder: widget.builder,
                    tabs: _tabs,
                  ),
                ),
              ),
            ],
            body: NotificationListener<ScrollUpdateNotification>(
              onNotification: _onScroll,
              child: TabBarView(
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    NestedTabList(name: _tabs[i], tint: i * 120),
                ],
              ),
            ),
          ),
        ),
      );
}

/// A list inside a [NestedScrollView] that starts below the header and remembers its position.
class NestedTabList extends StatelessWidget {
  const NestedTabList({super.key, required this.name, this.tint = 0});

  final String name;
  final double tint;

  @override
  Widget build(BuildContext context) => Builder(
        builder: (context) => CustomScrollView(
          key: PageStorageKey(name),
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context)),
            SliverList.builder(
              itemCount: 40,
              itemBuilder: (_, index) => ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      HSLColor.fromAHSL(1, (tint + index * 9) % 360, 0.6, 0.5).toColor(),
                  foregroundColor: Colors.white,
                  child: Text('${index + 1}'),
                ),
                title: Text('$name ${index + 1}'),
              ),
            ),
            SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
          ],
        ),
      );
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  const _HeaderDelegate({
    required this.top,
    required this.pull,
    required this.builder,
    required this.tabs,
  });

  final double top;
  final ValueNotifier<double> pull;
  final HeaderBuilder builder;
  final List<String> tabs;

  @override
  double get minExtent => top + HeaderFrame.toolbarHeight + kTextTabBarHeight;

  @override
  double get maxExtent => minExtent + 230;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final range = maxExtent - minExtent;
    final extent = maxExtent - shrinkOffset.clamp(0.0, range);
    return ValueListenableBuilder(
      valueListenable: pull,
      builder: (context, pull, tabBar) => OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: extent + pull,
        maxHeight: extent + pull,
        child: Material(
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (_, constraints) => Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRect(
                        child: builder(
                          HeaderFrame(
                            size: constraints.biggest,
                            collapse: (shrinkOffset / range).clamp(0.0, 1.0),
                            pull: pull,
                            top: top,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 4,
                        top: top + 4,
                        child: const BackButton(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              tabBar!,
            ],
          ),
        ),
      ),
      child: TabBar(tabs: [for (final tab in tabs) Tab(text: tab)]),
    );
  }

  @override
  bool shouldRebuild(_HeaderDelegate old) => old.top != top || old.builder != builder;
}
