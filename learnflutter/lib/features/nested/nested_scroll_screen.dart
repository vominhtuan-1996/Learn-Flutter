import 'package:flutter/material.dart';
import 'package:learnflutter/features/nested/nested_scroll_kind.dart';

class NestedScrollScreen extends StatelessWidget {
  const NestedScrollScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final titleStyle =
        Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700);
    return Scaffold(
      appBar: AppBar(title: const Text('Nested Scroll')),
      body: ListView(
        padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
        children: [
          for (final group in NestedScrollGroup.values) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
              child: Text(group.title, style: titleStyle),
            ),
            for (final kind in NestedScrollKind.values.where((kind) => kind.group == group))
              ListTile(
                leading: CircleAvatar(child: Icon(kind.icon, size: 22)),
                title: Text(kind.title),
                subtitle: Text(kind.hint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => kind.page),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
