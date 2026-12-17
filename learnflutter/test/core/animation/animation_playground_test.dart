import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/animation/animation_screen.dart';
import 'package:learnflutter/core/animation/core_anim/core_anim.dart';
import 'package:learnflutter/core/animation/core_anim/core_anim_playground_screen.dart';
import 'package:learnflutter/core/animation/widget/icon_animation_widget.dart';
import 'package:learnflutter/core/animation/widget/ripple_animation_widget.dart';
import 'package:learnflutter/core/animation/widget/scale_translate.dart';
import 'package:learnflutter/core/utils/device_dimension.dart';

Widget _app(Widget child) => MaterialApp(
      home: Builder(builder: (context) {
        DeviceDimension().initValue(context);
        return child;
      }),
    );

Future<void> _frames(WidgetTester tester, [int count = 40]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

double _scaleOf(WidgetTester tester, Finder child) {
  final transform = find.ancestor(of: child, matching: find.byType(Transform)).first;
  return tester.widget<Transform>(transform).transform.storage[0];
}

void main() {
  testWidgets('core anim still animates after the playground is reopened', (tester) async {
    for (var visit = 0; visit < 2; visit++) {
      await tester.pumpWidget(_app(const CoreAnimPlaygroundScreen()));
      final icon = find.byIcon(Icons.touch_app);
      final rest = _scaleOf(tester, icon);

      final gesture = await tester.startGesture(tester.getCenter(icon));
      await _frames(tester);
      expect(_scaleOf(tester, icon), lessThan(rest), reason: 'visit $visit');

      await gesture.up();
      await _frames(tester);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('timeline cards are visible before the first tap', (tester) async {
    await tester.pumpWidget(_app(const CoreAnimPlaygroundScreen()));
    await tester.tap(find.text('Timeline'));
    await _frames(tester);
    for (final label in ['Tap to Play', 'Multi-track']) {
      final opacity = find.ancestor(of: find.text(label), matching: find.byType(Opacity)).first;
      expect(tester.widget<Opacity>(opacity).opacity, 1, reason: label);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('deleting two items in a row removes exactly those two', (tester) async {
    await tester.pumpWidget(_app(const CoreAnimPlaygroundScreen()));
    await tester.tap(find.text('Full List'));
    await _frames(tester);
    final delete = find.byIcon(Icons.delete_outline);
    await tester.tap(delete.at(0));
    await tester.tap(delete.at(1));
    await _frames(tester);
    expect(find.text('Item #1'), findsNothing);
    expect(find.text('Item #2'), findsNothing);
    expect(find.text('Item #3'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('pressBounce starts at 1, dips, then returns to 1', () {
    double scaleAt(double t) {
      late double value;
      TimelineEffect(
        steps: AnimPresets.pressBounce().steps,
        builder: (v, child) {
          value = v;
          return child;
        },
      ).build(t, const SizedBox());
      return value;
    }

    expect(scaleAt(0), 1);
    expect(scaleAt(0.25), closeTo(0.88, 0.001));
    expect(scaleAt(1), 1);
  });

  testWidgets('icon and ripple move without a tap', (tester) async {
    await tester.pumpWidget(_app(const Column(children: [
      IconAnimationWidget(),
      IconAnimationWidget(isRotate: true, icon: Icons.alarm),
      RippleAnimationWidget(),
    ])));
    expect(find.byIcon(Icons.alarm), findsOneWidget);
    double heart() => tester.widget<ScaleTransition>(find.byType(ScaleTransition)).scale.value;
    Size wave() => tester.getSize(find
        .descendant(of: find.byType(RippleAnimationWidget), matching: find.byType(Container))
        .first);
    final heartBefore = heart();
    final waveBefore = wave();
    await tester.pump(const Duration(milliseconds: 300));
    expect(heart(), isNot(heartBefore));
    expect(wave(), isNot(waveBefore));
  });

  testWidgets('carousel keeps neighbours visible', (tester) async {
    final controller = PageController(viewportFraction: 0.7);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(PageView.builder(
      controller: controller,
      itemCount: 3,
      itemBuilder: (_, i) =>
          ScaleTranslateBuilder(index: i, pageController: controller, child: Text('page $i')),
    )));
    expect(_scaleOf(tester, find.text('page 0')), 1);
    expect(_scaleOf(tester, find.text('page 1')), inInclusiveRange(0.7, 0.85));
  });

  testWidgets('gallery renders every section without errors', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const TransitionsHomePage()));
    for (var i = 0; i < 12; i++) {
      await tester.dragFrom(const Offset(8, 700), const Offset(0, -200));
      await _frames(tester, 5);
      expect(tester.takeException(), isNull);
    }
    expect(find.textContaining('Open Hero demo'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
