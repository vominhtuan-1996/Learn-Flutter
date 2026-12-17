import 'package:flutter/material.dart';
import 'package:learnflutter/features/custom_scroll/custom_scroll_kind.dart';
import 'package:learnflutter/features/custom_scroll/custom_scroll_page.dart';

class CustomScrollScreen extends StatelessWidget {
  const CustomScrollScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Custom Scroll')),
        body: CustomScrollView(
          slivers: [
            for (final (title, isAdvanced) in const [('Cơ bản', false), ('Nâng cao', true)]) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    title,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              SliverList.list(
                children: [
                  for (final kind in CustomScrollKind.values)
                    if (kind.isAdvanced == isAdvanced)
                      ListTile(
                        leading: CircleAvatar(child: Icon(kind.icon, size: 22)),
                        title: Text(kind.title),
                        subtitle: Text(kind.hint),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => CustomScrollPage(kind: kind)),
                        ),
                      ),
                ],
              ),
            ],
            SliverPadding(
              padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
            ),
          ],
        ),
      );
}
