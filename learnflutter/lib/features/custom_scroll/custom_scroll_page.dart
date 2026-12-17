import 'package:flutter/material.dart';
import 'package:learnflutter/features/custom_scroll/custom_scroll_kind.dart';
import 'package:learnflutter/features/custom_scroll/widgets/pinned_scene.dart';

class CustomScrollPage extends StatelessWidget {
  const CustomScrollPage({super.key, required this.kind});

  final CustomScrollKind kind;

  @override
  Widget build(BuildContext context) {
    final scene = kind.scene;
    return Scaffold(
      appBar: AppBar(title: Text(kind.title)),
      body: CustomScrollView(
        slivers: [
          if (scene != null) ...[
            SliverToBoxAdapter(
              child: _Note(icon: Icons.keyboard_double_arrow_down_rounded, text: kind.hint),
            ),
            PinnedScene(builder: scene),
            const SliverToBoxAdapter(
              child: _Note(
                icon: Icons.keyboard_double_arrow_up_rounded,
                text: 'Cuộn ngược lên để tua lại',
              ),
            ),
          ] else
            ...kind.slivers!(context),
          SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
        ],
      ),
    );
  }
}

/// Ordinary content before and after the scene, to show how it takes over and lets go.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          children: [
            Icon(icon, size: 36),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      );
}
