import 'package:flutter/material.dart';
import 'package:learnflutter/features/nested/widgets/nested_header_view.dart';

/// The app bar leaves when scrolling down and is back at the first pull up.
class FloatingBarDemo extends StatelessWidget {
  const FloatingBarDemo({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: NestedScrollView(
          floatHeaderSlivers: true,
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverOverlapAbsorber(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
              sliver: SliverAppBar(
                title: const Text('Thanh nổi'),
                floating: true,
                snap: true,
                forceElevated: innerBoxIsScrolled,
              ),
            ),
          ],
          body: const NestedTabList(name: 'Dòng'),
        ),
      );
}

/// A pinned tab bar over tabs that each remember how far they were scrolled.
class PinnedTabsDemo extends StatelessWidget {
  const PinnedTabsDemo({super.key});

  static const _tabs = ['Nhạc', 'Phim', 'Sách'];

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: _tabs.length,
        child: Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverOverlapAbsorber(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                sliver: SliverAppBar.medium(
                  title: const Text('Thư viện'),
                  forceElevated: innerBoxIsScrolled,
                  bottom: TabBar(tabs: [for (final tab in _tabs) Tab(text: tab)]),
                ),
              ),
            ],
            body: TabBarView(
              children: [
                for (var i = 0; i < _tabs.length; i++) NestedTabList(name: _tabs[i], tint: i * 120),
              ],
            ),
          ),
        ),
      );
}
