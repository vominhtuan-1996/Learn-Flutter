import 'package:flutter/material.dart';
import 'package:learnflutter/features/test_screen/catalog/demo_item.dart';

/// Searchable list of demos: search box, one chip per group, then the groups themselves.
class DemoCatalogView extends StatefulWidget {
  const DemoCatalogView({super.key, required this.groups});

  final List<DemoGroup> groups;

  @override
  State<DemoCatalogView> createState() => _DemoCatalogViewState();
}

class _DemoCatalogViewState extends State<DemoCatalogView> {
  final _searchController = TextEditingController();
  String? _selectedGroup;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim();
    final isFiltering = query.isNotEmpty || _selectedGroup != null;
    final groups = searchDemos(
      widget.groups
          .where((g) => _selectedGroup == null || g.title == _selectedGroup)
          .toList(),
      query,
      titleOf: (item) => item.titleOf(context),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Tìm demo: map, camera, bản đồ...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Xoá từ khoá',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_searchController.clear),
                    ),
              isDense: true,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final group in widget.groups)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(group.title),
                    selected: _selectedGroup == group.title,
                    onSelected: (selected) => setState(
                        () => _selectedGroup = selected ? group.title : null),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: groups.isEmpty
              ? const Center(child: Text('Không tìm thấy demo phù hợp'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 100),
                  child: Column(
                    children: [
                      for (final group in groups)
                        _GroupTile(
                          // New key when filtering toggles, so groups open and close with it.
                          key: ValueKey('${group.title}-$isFiltering'),
                          group: group,
                          expanded: isFiltering,
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({super.key, required this.group, required this.expanded});

  final DemoGroup group;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      initiallyExpanded: expanded,
      leading: Icon(group.icon, color: group.color),
      title: Text(
        '${group.title} (${group.items.length})',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
      ),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      children: [
        for (final item in group.items) _DemoCard(item: item, group: group)
      ],
    );
  }
}

class _DemoCard extends StatelessWidget {
  const _DemoCard({required this.item, required this.group});

  final DemoItem item;
  final DemoGroup group;

  void _open(BuildContext context) {
    final route = item.route;
    if (route != null) {
      Navigator.of(context).pushNamed(route);
    } else {
      item.onTap?.call(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isInline = item.builder != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            ListTile(
              onTap: isInline ? null : () => _open(context),
              leading: CircleAvatar(
                backgroundColor: group.color.withValues(alpha: 0.12),
                child: Icon(group.icon, color: group.color, size: 18),
              ),
              title: Text(
                item.titleOf(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
              trailing: isInline
                  ? null
                  : Icon(
                      item.route != null
                          ? Icons.chevron_right
                          : Icons.play_arrow_rounded,
                      color: colors.onSurfaceVariant,
                    ),
            ),
            if (isInline)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: item.builder!(context),
              ),
          ],
        ),
      ),
    );
  }
}
