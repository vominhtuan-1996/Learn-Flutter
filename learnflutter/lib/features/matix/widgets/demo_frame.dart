import 'package:flutter/material.dart';

/// Stage on top, explanation and controls below.
class DemoFrame extends StatelessWidget {
  const DemoFrame({
    super.key,
    required this.stage,
    required this.description,
    this.controls = const [],
  });

  final Widget stage;
  final String description;
  final List<Widget> controls;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Expanded(
            child: ClipRect(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.9,
                    colors: [Color(0xFF1E293B), Color(0xFF020617)],
                  ),
                ),
                child: SizedBox.expand(child: stage),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(description, style: Theme.of(context).textTheme.bodyMedium),
                if (controls.isNotEmpty) const SizedBox(height: 12),
                ...controls,
              ],
            ),
          ),
        ],
      );
}
