import 'package:flutter/material.dart';
import 'package:learnflutter/features/scroll_physic/scroll_effect.dart';
import 'package:learnflutter/features/scroll_physic/scroll_effect_page.dart';

class ScrollPhysicScreen extends StatelessWidget {
  const ScrollPhysicScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Scroll Physics')),
      body: ListView(
        padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
        children: [
          for (final group in ScrollEffectGroup.values) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
              child: Text(
                group.title,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            for (final effect in ScrollEffect.values.where((effect) => effect.group == group))
              ListTile(
                leading: CircleAvatar(child: Icon(effect.icon, size: 22)),
                title: Text(effect.title),
                subtitle: Text(effect.hint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ScrollEffectPage(effect: effect)),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
