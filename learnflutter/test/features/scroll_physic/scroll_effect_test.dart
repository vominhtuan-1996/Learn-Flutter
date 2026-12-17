import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/scroll_physic/extension/scroll_physics/advanced_scroll_physics.dart';
import 'package:learnflutter/features/scroll_physic/scroll_effect.dart';
import 'package:learnflutter/features/scroll_physic/scroll_effect_page.dart';
import 'package:learnflutter/features/scroll_physic/scroll_physic_screen.dart';

const _extent = 132.0;

void main() {
  const both = TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android});

  Future<void> open(WidgetTester tester, ScrollEffect effect) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: ScrollEffectPage(effect: effect)));
    await tester.pumpAndSettle();
  }

  ScrollPosition position(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable)).position;

  final list = find.byType(ListView);

  Future<double> fling(WidgetTester tester, double distance, [double speed = 2000]) async {
    await tester.fling(list, Offset(0, distance), speed);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    return position(tester).pixels;
  }

  Matcher onItem() => predicate<double>(
        (pixels) => (pixels / _extent - (pixels / _extent).round()).abs() < 0.01,
        'stops on an item',
      );

  group('basic', () {
    testWidgets('bounces even when everything fits', (tester) async {
      await open(tester, ScrollEffect.alwaysBounce);
      final gesture = await tester.startGesture(tester.getCenter(list));
      await gesture.moveBy(const Offset(0, 40));
      await gesture.moveBy(const Offset(0, 60));
      await tester.pump();
      expect(position(tester).pixels, lessThan(0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(position(tester).pixels, 0);
    }, variant: both);

    testWidgets('locked does not move, no bounce stays inside', (tester) async {
      await open(tester, ScrollEffect.locked);
      expect(await fling(tester, -300), 0);
      await open(tester, ScrollEffect.noBounce);
      final gesture = await tester.startGesture(tester.getCenter(list));
      for (var i = 0; i < 5; i++) {
        await gesture.moveBy(const Offset(0, 50));
        expect(position(tester).pixels, 0);
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: both);

    testWidgets('reversed keeps going the same way after letting go', (tester) async {
      await open(tester, ScrollEffect.reversed);
      position(tester).jumpTo(3000);
      await tester.pump();
      final gesture = await tester.startGesture(tester.getCenter(list));
      for (var i = 0; i < 8; i++) {
        await gesture.moveBy(const Offset(0, -20), timeStamp: Duration(milliseconds: 10 * i));
      }
      final dragged = position(tester).pixels;
      expect(dragged, lessThan(3000));
      await gesture.up(timeStamp: const Duration(milliseconds: 80));
      await tester.pumpAndSettle();
      expect(position(tester).pixels, lessThan(dragged));
    }, variant: both);

    testWidgets('slow also slows the fling', (tester) async {
      await open(tester, ScrollEffect.noBounce);
      final normal = await fling(tester, -300);
      await open(tester, ScrollEffect.slow);
      expect(await fling(tester, -300), lessThan(normal / 2.5));
    }, variant: both);

    testWidgets('spring back leaves the middle of the list alone', (tester) async {
      await open(tester, ScrollEffect.springBack);
      position(tester).jumpTo(3000);
      await tester.drag(list, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(position(tester).pixels, inInclusiveRange(3000, 3400)); // Used to jump to the end.
      position(tester).jumpTo(0);
      expect(await fling(tester, 300), 0);
    }, variant: both);
  });

  group('physics', () {
    for (final effect in ScrollEffect.values.where((effect) => effect.ticks)) {
      testWidgets('${effect.name} always ends on an item', (tester) async {
        await open(tester, effect);
        for (final (distance, speed) in const [
          (-300.0, 900.0),
          (-200.0, 3000.0),
          (-60.0, 200.0),
          (150.0, 1500.0),
          (-300.0, 6000.0),
        ]) {
          expect(await fling(tester, distance, speed), onItem());
        }
        expect(position(tester).pixels, greaterThan(0));
      }, variant: both);
    }

    testWidgets('one item per swipe, however hard', (tester) async {
      await open(tester, ScrollEffect.oneItem);
      for (var i = 1; i <= 3; i++) {
        expect(await fling(tester, -60, 7000), closeTo(i * _extent, 1));
      }
    });

    testWidgets('roulette travels further than normal', (tester) async {
      await open(tester, ScrollEffect.snap);
      final normal = await fling(tester, -300, 3000);
      await open(tester, ScrollEffect.roulette);
      expect(await fling(tester, -300, 3000), greaterThan(normal * 1.4));
    });

    testWidgets('honey stops early, turbo adds up', (tester) async {
      await open(tester, ScrollEffect.noBounce);
      final normal = await fling(tester, -300);
      await open(tester, ScrollEffect.honey);
      final honey = await fling(tester, -300);
      expect(honey, greaterThan(0));
      expect(honey, lessThan(normal / 2));

      Future<double> fastest(ScrollEffect effect) async {
        await open(tester, effect);
        for (var i = 0; i < 2; i++) {
          await tester.fling(list, const Offset(0, -200), 3000);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 60));
        }
        expect(position(tester).outOfRange, isFalse);
        final speed = position(tester).activity!.velocity;
        await tester.pumpAndSettle();
        return speed;
      }

      expect(
        await fastest(ScrollEffect.turbo),
        greaterThan(await fastest(ScrollEffect.jelly) * 1.3),
      );
    });

    testWidgets('gravity always ends on the floor, one way never goes back', (tester) async {
      await open(tester, ScrollEffect.gravity);
      expect(position(tester).pixels, position(tester).maxScrollExtent);
      expect(await fling(tester, 300, 5000), position(tester).maxScrollExtent);

      await open(tester, ScrollEffect.oneWay);
      final down = await fling(tester, -300);
      expect(down, greaterThan(0));
      expect(await fling(tester, 300), down);
    }, variant: both);

    testWidgets('tether comes home from anywhere', (tester) async {
      await open(tester, ScrollEffect.tether);
      expect(await fling(tester, -300, 4000), closeTo(0, 0.5));
    }, variant: both);

    testWidgets('pinball turns around at the ends', (tester) async {
      await open(tester, ScrollEffect.pinball);
      position(tester).jumpTo(position(tester).maxScrollExtent - 100);
      await tester.pump();
      await tester.fling(list, const Offset(0, -60), 4000);
      await tester.pump(); // The first frame only starts the clock.
      await tester.pump(const Duration(milliseconds: 400));
      expect(position(tester).activity!.velocity, lessThan(0));
      await tester.pumpAndSettle();
    }, variant: both);
  });

  test('simulations stay in range, stay continuous and come to an end', () {
    final simulations = <Simulation>[
      for (final velocity in [-9000.0, -300.0, 300.0, 9000.0]) ...[
        PinballSimulation(position: 500, velocity: velocity, min: 0, max: 1000),
        GravitySimulation(position: 500, velocity: velocity, ceiling: 0, floor: 1000),
      ],
      GravitySimulation(position: 0, velocity: 0, ceiling: 0, floor: 1000),
    ];
    for (final simulation in simulations) {
      var previous = simulation.x(0);
      var time = 0.0;
      while (!simulation.isDone(time)) {
        time += 1 / 120;
        expect(time, lessThan(30), reason: 'never ends');
        final now = simulation.x(time);
        expect(now, inInclusiveRange(0, 1000));
        expect((now - previous).abs(), lessThan(100), reason: 'jumped at $time');
        previous = now;
      }
    }
  });

  for (final effect in ScrollEffect.values.where((effect) => effect.effect != null)) {
    testWidgets('${effect.name} draws through flings and both ends', (tester) async {
      await open(tester, effect);
      for (final (distance, speed) in const [(-300.0, 6000.0), (300.0, 9000.0), (200.0, 1000.0)]) {
        await tester.fling(list, Offset(0, distance), speed);
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull);
        }
      }
      await tester.pumpAndSettle(); // The motion ticker stops by itself.
      expect(find.text('0 px/s'), findsOneWidget);
      await tester.fling(list, const Offset(0, -300), 6000);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(const SizedBox()); // Leaving mid-fling is safe.
      expect(tester.takeException(), isNull);
    }, variant: both);
  }

  testWidgets('the menu lists and opens every effect', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ScrollPhysicScreen()));
    for (final effect in ScrollEffect.values) {
      final tile = find.widgetWithText(ListTile, effect.title);
      await tester.scrollUntilVisible(tile, 120);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(tester.widget<ScrollEffectPage>(find.byType(ScrollEffectPage)).effect, effect);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    expect(ScrollEffect.values.where((e) => e.group != ScrollEffectGroup.basic), hasLength(20));
  });
}
