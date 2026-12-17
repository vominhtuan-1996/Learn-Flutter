import 'dart:async';

import 'package:flutter/material.dart';
import 'package:learnflutter/core/utils/vn_format.dart';
import 'package:learnflutter/shared/widgets/display/balance_bar.dart';
import 'package:learnflutter/shared/widgets/navigation/sliver_appbar/sliver_menu_header.dart';

export 'package:learnflutter/shared/widgets/navigation/sliver_appbar/balance_bar.dart'
    show BalanceInfo;
export 'package:learnflutter/shared/widgets/navigation/sliver_appbar/sliver_menu_header.dart'
    show SliverMenuAction;

class SliverMenuItem {
  const SliverMenuItem({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;
}

class SliverMenuGroup {
  const SliverMenuGroup({required this.title, required this.color, required this.items});

  final String title;
  final Color color;
  final List<SliverMenuItem> items;
}

/// Menu of grouped functions under a collapsing header.
///
/// The group chips follow the scroll position, and tapping one scrolls to its group.
class SliverAppMenu extends StatefulWidget {
  const SliverAppMenu({
    super.key,
    required this.balance,
    required this.actions,
    required this.groups,
    this.notificationCount = 0,
    this.onNotificationTap,
  });

  final BalanceInfo balance;

  /// Shortcuts in the header. Four fit best.
  final List<SliverMenuAction> actions;
  final List<SliverMenuGroup> groups;
  final int notificationCount;
  final VoidCallback? onNotificationTap;

  @override
  State<SliverAppMenu> createState() => _SliverAppMenuState();
}

class _SliverAppMenuState extends State<SliverAppMenu> {
  static const _scrollDuration = Duration(milliseconds: 350);

  final _scroll = ScrollController();
  final _query = TextEditingController();
  final _searchFocus = FocusNode();
  final _viewportKey = GlobalKey();
  late List<GlobalKey> _groupKeys = _createKeys();

  int _activeGroup = 0;

  /// Set while a chip tap is scrolling, so the chips do not flicker through the groups between.
  bool _isJumping = false;
  bool _isFollowScheduled = false;

  List<GlobalKey> _createKeys() => [for (final _ in widget.groups) GlobalKey()];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(SliverAppMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groups.length != widget.groups.length) {
      _groupKeys = _createKeys();
      _activeGroup = 0;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _query.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  SliverMenuHeaderDelegate get _header => SliverMenuHeaderDelegate(
        topPadding: MediaQuery.paddingOf(context).top,
        balance: widget.balance,
        actions: widget.actions,
        search: _SearchField(controller: _query, focusNode: _searchFocus, onChanged: _onQuery),
        onSearchTap: _openSearch,
        notificationCount: widget.notificationCount,
        onNotificationTap: widget.onNotificationTap,
      );

  double get _foldDistance => _header.maxExtent - _header.minExtent;

  void _onQuery(String _) => setState(() {});

  Future<void> _scrollTo(double offset) => MediaQuery.disableAnimationsOf(context)
      ? Future.sync(() => _scroll.jumpTo(offset))
      : _scroll.animateTo(offset, duration: _scrollDuration, curve: Curves.easeInOut);

  Future<void> _openSearch() async {
    await _scrollTo(0);
    if (mounted) _searchFocus.requestFocus();
  }

  /// Never leaves the header half folded.
  bool _snapHeader(ScrollEndNotification notification) {
    if (notification.depth != 0 || _isJumping) return false;
    final offset = _scroll.offset;
    final fold = _foldDistance;
    if (offset <= 0 || offset >= fold) return false;
    final canFold = _scroll.position.maxScrollExtent >= fold;
    final target = canFold && offset > fold / 2 ? fold : 0.0;
    // Not during the notification: the scroll position is still finishing its activity.
    scheduleMicrotask(() {
      if (mounted && _scroll.hasClients) _scrollTo(target);
    });
    return false;
  }

  /// The titles only move when the page is laid out, after the scroll position has changed.
  void _onScroll() {
    if (_isFollowScheduled) return;
    _isFollowScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isFollowScheduled = false;
      if (mounted) _followScroll();
    });
  }

  /// Highlights the last group whose title has reached the chips.
  void _followScroll() {
    if (_isJumping) return;
    final viewport = _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null) return;
    final line = _header.minExtent + _GroupChips.height + 24;
    var active = 0;
    for (final (index, key) in _groupKeys.indexed) {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) return;
      if (box.localToGlobal(Offset.zero, ancestor: viewport).dy <= line) active = index;
    }
    // A short last group can never reach the top.
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 1 && position.maxScrollExtent > 0) {
      active = _groupKeys.length - 1;
    }
    if (active != _activeGroup) setState(() => _activeGroup = active);
  }

  Future<void> _showGroup(int index) async {
    final target = _groupKeys[index].currentContext;
    if (target == null) return;
    setState(() {
      _activeGroup = index;
      _isJumping = true;
    });
    if (index == 0) {
      await _scrollTo(0);
    } else {
      await Scrollable.ensureVisible(
        target,
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : _scrollDuration,
        curve: Curves.easeInOut,
      );
    }
    _isJumping = false;
  }

  List<SliverMenuItem> _search(String query) {
    final words = foldVietnamese(query).split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
    return [
      for (final group in widget.groups)
        for (final item in group.items)
          if (words.every(foldVietnamese('${group.title} ${item.title}').contains)) item,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim();
    return Scaffold(
      body: NotificationListener<ScrollEndNotification>(
        onNotification: _snapHeader,
        child: CustomScrollView(
          key: _viewportKey,
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPersistentHeader(pinned: true, delegate: _header),
            if (query.isEmpty) ..._buildGroups() else _buildResults(_search(query)),
            SliverToBoxAdapter(
              child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildGroups() => [
        SliverPersistentHeader(
          pinned: true,
          delegate: _GroupChips(
            groups: widget.groups,
            active: _activeGroup,
            onSelected: _showGroup,
          ),
        ),
        for (final (index, group) in widget.groups.indexed) ...[
          SliverToBoxAdapter(
            key: ValueKey('title-$index'),
            child: Padding(
              key: _groupKeys[index],
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                group.title,
                style:
                    Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          _ItemGrid(items: group.items, colorOf: (_) => group.color),
        ],
      ];

  Widget _buildResults(List<SliverMenuItem> items) {
    if (items.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: Text('Không tìm thấy chức năng phù hợp')),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.only(top: 16),
      sliver: _ItemGrid(
        items: items,
        colorOf: (item) => widget.groups.firstWhere((g) => g.items.contains(item)).color,
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.focusNode, required this.onChanged});

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 42,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: 14, color: colors.onSurface),
        decoration: InputDecoration(
          hintText: 'Tìm kiếm chức năng',
          filled: true,
          fillColor: colors.surface,
          contentPadding: EdgeInsets.zero,
          prefixIcon: Icon(Icons.search_rounded, color: colors.onSurfaceVariant),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Xoá từ khoá',
                  icon: Icon(Icons.close_rounded, color: colors.onSurfaceVariant),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _GroupChips extends SliverPersistentHeaderDelegate {
  const _GroupChips({required this.groups, required this.active, required this.onSelected});

  static const double height = 56;

  final List<SliverMenuGroup> groups;
  final int active;
  final ValueChanged<int> onSelected;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  bool shouldRebuild(_GroupChips oldDelegate) =>
      oldDelegate.active != active || oldDelegate.groups != groups;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: overlapsContent ? 2 : 0,
        // Not a lazy list: a chip has to exist to scroll itself into view.
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final (index, group) in groups.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _Chip(
                    label: group.title,
                    isActive: index == active,
                    onTap: () => onSelected(index),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// Scrolls itself into view when it becomes the active one.
class _Chip extends StatefulWidget {
  const _Chip({required this.label, required this.isActive, required this.onTap});

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> {
  @override
  void didUpdateWidget(_Chip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isActive || oldWidget.isActive) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Only the row of chips: ensureVisible would also scroll the page.
      final row = Scrollable.of(context).position;
      row.ensureVisible(
        context.findRenderObject()!,
        alignment: 0.5,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Center(
        child: ChoiceChip(
          label: Text(widget.label),
          selected: widget.isActive,
          showCheckmark: false,
          onSelected: (_) => widget.onTap(),
        ),
      );
}

class _ItemGrid extends StatelessWidget {
  const _ItemGrid({required this.items, required this.colorOf});

  final List<SliverMenuItem> items;
  final Color Function(SliverMenuItem item) colorOf;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 104,
            // Two lines of text, at whatever size the system asks for.
            mainAxisExtent: 74 + MediaQuery.textScalerOf(context).scale(34),
            crossAxisSpacing: 4,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            final color = colorOf(item);
            return InkWell(
              onTap: item.onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Column(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(item.icon, color: color),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.25),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
}
