import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

Color _tint(int index) => HSLColor.fromAHSL(1, index * 29 % 360, 0.6, 0.5).toColor();

class _Row extends StatelessWidget {
  const _Row({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: CircleAvatar(
          backgroundColor: _tint(index),
          foregroundColor: Colors.white,
          child: Text('${index + 1}'),
        ),
        title: Text('Dòng ${index + 1}'),
      );
}

/// A tall title that shrinks into a toolbar and stays at the top.
List<Widget> shrinkingHeader(BuildContext context) => [
      SliverPersistentHeader(
        pinned: true,
        delegate: _ShrinkingHeaderDelegate(
          color: Theme.of(context).colorScheme.primary,
          textColor: Theme.of(context).colorScheme.onPrimary,
        ),
      ),
      SliverList.builder(itemCount: 40, itemBuilder: (_, index) => _Row(index: index)),
    ];

class _ShrinkingHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _ShrinkingHeaderDelegate({required this.color, required this.textColor});

  final Color color;
  final Color textColor;

  @override
  double get minExtent => 64;

  @override
  double get maxExtent => 240;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    return Material(
      color: color,
      elevation: overlapsContent ? 4 : 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.lerp(const Alignment(0, -0.35), Alignment.centerLeft, t)!,
              child: Icon(Icons.landscape_rounded, size: lerpDouble(96, 32, t), color: textColor),
            ),
            Align(
              alignment: Alignment.lerp(const Alignment(0, 0.7), Alignment.centerLeft, t)!,
              child: Padding(
                padding: EdgeInsets.only(left: lerpDouble(0, 46, t)!),
                child: Text(
                  'Đà Lạt',
                  style: TextStyle(
                    color: textColor,
                    fontSize: lerpDouble(40, 22, t),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_ShrinkingHeaderDelegate old) =>
      old.color != color || old.textColor != textColor;
}

/// Each group keeps its title at the top until the next group pushes it out.
List<Widget> stickyGroups(BuildContext context) => [
      for (var group = 0; group < 6; group++)
        SliverMainAxisGroup(
          slivers: [
            PinnedHeaderSliver(
              child: Container(
                color: _tint(group * 3),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(
                  'Nhóm ${group + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SliverList.builder(itemCount: 8, itemBuilder: (_, index) => _Row(index: index)),
          ],
        ),
    ];

/// A carousel, a grid and a list that scroll as one.
List<Widget> mixedSlivers(BuildContext context) {
  Widget title(String text) => SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        sliver: SliverToBoxAdapter(
          child: Text(text, style: Theme.of(context).textTheme.titleLarge),
        ),
      );
  Widget tile(int index) => DecoratedBox(
        decoration: BoxDecoration(color: _tint(index), borderRadius: BorderRadius.circular(16)),
      );
  return [
    title('Hàng ngang'),
    SliverToBoxAdapter(
      child: SizedBox(
        height: 130,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: 12,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, index) => SizedBox(width: 200, child: tile(index)),
        ),
      ),
    ),
    title('Lưới'),
    SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 140,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: 12,
        itemBuilder: (_, index) => tile(index + 4),
      ),
    ),
    title('Danh sách'),
    SliverList.builder(itemCount: 30, itemBuilder: (_, index) => _Row(index: index)),
  ];
}
