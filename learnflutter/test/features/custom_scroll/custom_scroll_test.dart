import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/custom_scroll/custom_scroll_kind.dart';
import 'package:learnflutter/features/custom_scroll/custom_scroll_page.dart';
import 'package:learnflutter/features/custom_scroll/custom_scroll_screen.dart';
import 'package:learnflutter/features/custom_scroll/widgets/pinned_scene.dart';

void main() {
  ScrollPosition position(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  testWidgets('a scene stays put while it plays, then scrolls away', (tester) async {
    final seen = <double>[];
    const scene = Key('scene');
    await tester.pumpWidget(MaterialApp(
      home: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
          PinnedScene(
            screens: 2,
            builder: (size, progress) {
              seen.add(progress);
              return const SizedBox.expand(key: scene);
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 900)),
        ],
      ),
    ));
    Future<(double, double)> at(double offset) async {
      position(tester).jumpTo(offset);
      await tester.pump();
      return (tester.getTopLeft(find.byKey(scene)).dy, seen.last);
    }

    // The test screen is 600 high, so the scene plays over 1200.
    expect(await at(0), (100, 0));
    expect(await at(100), (0, 0));
    expect(await at(700), (0, 0.5));
    expect(await at(1300), (0, 1));
    expect(await at(1500), (-200, 1));
    expect(await at(400), (0, 0.25)); // And back again.
  });

  for (final kind in CustomScrollKind.values) {
    testWidgets('${kind.name} draws from start to end, in any shape of screen', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      for (final size in const [Size(390, 844), Size(320, 480), Size(844, 390)]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(key: UniqueKey(), home: CustomScrollPage(kind: kind)),
        );
        for (var i = 0; i <= 40; i++) {
          position(tester).jumpTo(position(tester).maxScrollExtent * i / 40);
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$size step $i');
        }
      }
    });
  }

  testWidgets('the header shrinks but stays', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CustomScrollPage(kind: CustomScrollKind.shrinking)),
    );
    final top = tester.getTopLeft(find.byType(CustomScrollView)).dy;
    position(tester).jumpTo(600);
    await tester.pump();
    final title = tester.getRect(find.text('Đà Lạt'));
    expect(title.top, greaterThanOrEqualTo(top));
    expect(title.bottom, lessThanOrEqualTo(top + 64));
  });

  testWidgets('the menu lists and opens every demo', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CustomScrollScreen()));
    for (final kind in CustomScrollKind.values) {
      final tile = find.widgetWithText(ListTile, kind.title);
      await tester.scrollUntilVisible(tile, 120);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(tester.widget<CustomScrollPage>(find.byType(CustomScrollPage)).kind, kind);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
