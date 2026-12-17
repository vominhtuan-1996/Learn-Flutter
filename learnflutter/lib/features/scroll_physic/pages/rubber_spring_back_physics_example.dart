import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/base_loading.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/rubber_band_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/rubber_spring_back_physics.dart';

class RubberSpringBackPhysicsExample extends StatefulWidget {
  /// Example of using [RubberBandScrollPhysics] to create a rubber band effect when scrolling.
  const RubberSpringBackPhysicsExample({super.key});

  @override
  State<RubberSpringBackPhysicsExample> createState() => _RubberSpringBackPhysicsExampleState();
}

class _RubberSpringBackPhysicsExampleState extends State<RubberSpringBackPhysicsExample> {
  @override
  Widget build(BuildContext context) {
    return BaseLoading(
      child: ListView.builder(
        shrinkWrap: true,
        itemBuilder: (context, index) {
          return ListTile(
            title: Text('Item $index'),
          );
        },
        itemCount: 50,
        physics: const RubberSpringBackPhysics(),
      ),
    );
  }
}

class MyCustomScrollBehavior extends ScrollBehavior {
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const RubberSpringBackPhysics(); // hoặc RubberSpringBackPhysics
  }
}
