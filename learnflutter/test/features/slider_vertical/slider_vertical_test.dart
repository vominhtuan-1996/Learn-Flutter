import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/slider_vertical/progess_bar_custom.dart';
import 'package:learnflutter/features/slider_vertical/slider_liquid_glass.dart';
import 'package:learnflutter/features/slider_vertical/slider_vertical_screen.dart';
import 'package:learnflutter/features/slider_vertical/tab_render_widget.dart';

Widget _host(Widget child, {Size size = const Size(200, 40)}) => MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox.fromSize(size: size, child: child)),
      ),
    );

ProgressBar _bar({
  double value = 0,
  double min = 0,
  double max = 100,
  Axis axis = Axis.horizontal,
  int? divisions,
  bool jumpOnTap = true,
  ValueChanged<double>? onChanged,
}) =>
    ProgressBar(
      key: const ValueKey('bar'),
      value: value,
      min: min,
      max: max,
      axis: axis,
      divisions: divisions,
      jumpOnTap: jumpOnTap,
      showLabel: false,
      barColor: Colors.blue,
      thumbColor: Colors.red,
      onChanged: onChanged ?? (_) {},
    );

final _barFinder = find.byKey(const ValueKey('bar'));

void main() {
  group('ProgressBar', () {
    testWidgets('should map a tap to a value inside a non-zero min range',
        (tester) async {
      double? got;
      await tester.pumpWidget(
          _host(_bar(value: 10, min: 10, max: 20, onChanged: (v) => got = v)));

      await tester.tap(_barFinder); // centre
      expect(got, closeTo(15, 0.01));
    });

    testWidgets('should increase when dragged up in vertical mode',
        (tester) async {
      double? got;
      await tester.pumpWidget(_host(
        _bar(value: 50, axis: Axis.vertical, onChanged: (v) => got = v),
        size: const Size(40, 200),
      ));

      final rect = tester.getRect(_barFinder);
      await tester.tapAt(Offset(rect.center.dx, rect.top + 10));
      expect(got, greaterThan(90));

      await tester.tapAt(Offset(rect.center.dx, rect.bottom - 10));
      expect(got, lessThan(10));
    });

    testWidgets('should snap to divisions', (tester) async {
      double? got;
      await tester
          .pumpWidget(_host(_bar(divisions: 4, onChanged: (v) => got = v)));

      final rect = tester.getRect(_barFinder);
      await tester.tapAt(Offset(rect.left + rect.width * 0.3, rect.center.dy));
      expect(got, 25);
    });

    testWidgets(
        'should apply a new value from the parent but keep the dragged one otherwise',
        (tester) async {
      await tester.pumpWidget(_host(_bar(value: 20)));
      final render = tester.renderObject<RenderProgressBar>(_barFinder);
      expect(render.currentValue, 20);

      await tester.tap(_barFinder);
      expect(render.currentValue, closeTo(50, 0.01));

      await tester.pumpWidget(_host(_bar(value: 20))); // same value: no reset
      expect(render.currentValue, closeTo(50, 0.01));

      await tester.pumpWidget(_host(_bar(value: 80)));
      expect(render.currentValue, 80);
    });

    testWidgets('should move only by drag distance when jumpOnTap is off',
        (tester) async {
      double? got;
      await tester.pumpWidget(
          _host(_bar(value: 50, jumpOnTap: false, onChanged: (v) => got = v)));
      final rect = tester.getRect(_barFinder);

      await tester.tapAt(Offset(rect.left + 5, rect.center.dy));
      expect(got, isNull);

      await tester.dragFrom(
          Offset(rect.left + 5, rect.center.dy), Offset(rect.width / 4, 0));
      expect(got, greaterThan(60));
      expect(got, lessThan(80));
    });

    testWidgets('should report semantic increase through onChanged',
        (tester) async {
      final handle = tester.ensureSemantics();
      double? got;
      await tester.pumpWidget(
          _host(_bar(value: 50, divisions: 10, onChanged: (v) => got = v)));

      final node = tester.getSemantics(_barFinder);
      tester.binding.pipelineOwner.semanticsOwner!
          .performAction(node.id, SemanticsAction.increase);
      expect(got, 60);
      handle.dispose();
    });
  });

  group('TabRenderWidget', () {
    testWidgets('should report the thumb position and follow a new value',
        (tester) async {
      double? got;
      Widget build(double value) => _host(
            TabRenderWidget(
              key: const ValueKey('tab'),
              value: value,
              onChanged: (v) => got = v,
              tabColor: Colors.grey,
              thumbColor: Colors.blue,
            ),
            size: const Size(300, 80),
          );
      await tester.pumpWidget(build(0));

      final rect = tester.getRect(find.byKey(const ValueKey('tab')));
      await tester.dragFrom(
          Offset(rect.left + 20, rect.center.dy), Offset(rect.width, 0));
      expect(got, 1);

      // Parent overrides: thumb (40px, track inset 4) moves to 25%.
      await tester.pumpWidget(build(0.25));
      final thumb = find.byWidgetPredicate((w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).shape == BoxShape.circle &&
          (w.decoration as BoxDecoration).color == Colors.blue);
      const thumbMin = 4.0, thumbMax = 300 - 40 - 4.0;
      expect(tester.getRect(thumb).left - rect.left,
          closeTo(thumbMin + 0.25 * (thumbMax - thumbMin), 0.5));
    });
  });

  group('CustomSoftSlider', () {
    testWidgets('should keep the dragged value across parent rebuilds',
        (tester) async {
      double? got;
      Widget build() => _host(
            CustomSoftSlider(value: 10, onChanged: (v) => got = v),
            size: const Size(300, 60),
          );
      await tester.pumpWidget(build());
      await tester.tap(find.byType(Slider));
      await tester.pump();
      expect(got, closeTo(50, 2));

      await tester.pumpWidget(build());
      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.value, closeTo(50, 2));
    });
  });

  group('SliderVerticalScreen', () {
    Future<SliderVerticalScreenState> pumpScreen(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: SliderVerticalScreen()));
      return tester.state(find.byType(SliderVerticalScreen));
    }

    testWidgets('should drive the shared value from the vertical ProgressBar',
        (tester) async {
      final state = await pumpScreen(tester);
      final rect = tester.getRect(find.byKey(const ValueKey('progress-bar')));

      await tester.tapAt(Offset(rect.right - 14, rect.top + 6));
      await tester.pump();

      expect(state.value, greaterThan(95));
      expect(find.text(state.value.round().toString()), findsWidgets);
      final material = tester.widget<Slider>(find.byType(Slider));
      expect(material.value, state.value);
    });

    testWidgets('should keep the relative position when the range changes',
        (tester) async {
      final state = await pumpScreen(tester);
      expect(state.value, 50);

      await tester.tap(find.text('-50 → 50'));
      await tester.pump();
      expect(state.value, 0);
    });

    testWidgets('should snap the value when a step is chosen', (tester) async {
      final state = await pumpScreen(tester);
      final rect = tester.getRect(find.byKey(const ValueKey('progress-bar')));
      await tester
          .tapAt(Offset(rect.right - 14, rect.top + rect.height * 0.37));
      await tester.pump();

      await tester.tap(find.text('10'));
      await tester.pump();
      expect(state.value % 10, 0);
    });
  });
}
