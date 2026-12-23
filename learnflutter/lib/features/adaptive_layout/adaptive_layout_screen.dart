import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One pane on a phone, two on a wide screen or on both sides of a hinge. Arrow keys and
/// Ctrl/Cmd+N work with a keyboard.
class AdaptiveLayoutScreen extends StatefulWidget {
  const AdaptiveLayoutScreen({super.key});

  @override
  State<AdaptiveLayoutScreen> createState() => _AdaptiveLayoutScreenState();
}

class _AdaptiveLayoutScreenState extends State<AdaptiveLayoutScreen> {
  static const _twoPaneWidth = 600.0;

  int _count = 5;
  int _selected = 0;

  void _select(int index) => setState(() => _selected = index.clamp(0, _count - 1));
  void _add() => setState(() => _selected = _count++);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final hinge = media.displayFeatures
        .where((f) =>
            (f.type == DisplayFeatureType.hinge || f.type == DisplayFeatureType.fold) &&
            f.bounds.height >= media.size.height &&
            f.bounds.left > 0)
        .firstOrNull;
    final hasTwoPanes = hinge != null || media.size.width >= _twoPaneWidth;

    final list = FocusTraversalGroup(
      child: ListView(
        children: [
          for (var i = 0; i < _count; i++)
            ListTile(
              selected: i == _selected,
              title: Text('Thư ${i + 1}'),
              onTap: () {
                _select(i);
                if (hasTwoPanes) return;
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => Scaffold(appBar: AppBar(), body: _Detail(index: i)),
                ));
              },
            ),
        ],
      ),
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _select(_selected + 1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _select(_selected - 1),
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): _add,
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): _add,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(hasTwoPanes ? 'Hai khung' : 'Một khung'),
            actions: [
              IconButton(tooltip: 'Thêm (Ctrl/Cmd+N)', onPressed: _add, icon: const Icon(Icons.add)),
            ],
          ),
          body: hasTwoPanes
              ? Row(
                  children: [
                    SizedBox(width: hinge?.bounds.left ?? 280, child: list),
                    SizedBox(
                      width: hinge?.bounds.width ?? 1,
                      child: hinge == null ? const VerticalDivider(width: 1) : null,
                    ),
                    Expanded(child: FocusTraversalGroup(child: _Detail(index: _selected))),
                  ],
                )
              : list,
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) => Center(
        child: Text('Nội dung thư ${index + 1}', style: Theme.of(context).textTheme.headlineSmall),
      );
}
