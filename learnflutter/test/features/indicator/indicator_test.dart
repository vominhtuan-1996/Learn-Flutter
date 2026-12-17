import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/indicator/indicator_demo_page.dart';
import 'package:learnflutter/features/indicator/indicator_example_screen.dart';
import 'package:learnflutter/features/indicator/indicator_kind.dart';
import 'package:learnflutter/features/indicator/widgets/pull_indicator.dart';

void main() {
  const both = TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android});

  void useSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> run(WidgetTester tester, int milliseconds) async {
    for (var t = 0; t < milliseconds; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
  }

  Future<void> pull(WidgetTester tester, double distance) async {
    final gesture = await tester.startGesture(const Offset(195, 400));
    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(Offset(0, distance / 12));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pump();
  }

  for (final kind in IndicatorKind.values.where((k) => k != IndicatorKind.fetchMore)) {
    testWidgets('${kind.name} refreshes on a long pull only', (tester) async {
      useSize(tester, const Size(390, 800));
      await tester.pumpWidget(MaterialApp(home: IndicatorDemoPage(kind: kind)));
      await pull(tester, 60);
      await run(tester, 4000);
      expect(find.textContaining('thứ 1'), findsOneWidget);

      await pull(tester, 350);
      await run(tester, 1000);
      expect(find.bySemanticsLabel('Đang tải'), findsOneWidget);
      await run(tester, 4000);
      expect(find.textContaining('thứ 2'), findsOneWidget);
      await tester.pumpAndSettle(); // No animation is left running.
    }, variant: both);
  }

  testWidgets('fetch more waits for the data before it reports success', (tester) async {
    useSize(tester, const Size(390, 800));
    await tester.pumpWidget(
      const MaterialApp(home: IndicatorDemoPage(kind: IndicatorKind.fetchMore)),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    await pull(tester, -250);
    await run(tester, 1200);
    expect(find.text('Đang tải...'), findsOneWidget);
    expect(find.text('Đã tải thêm'), findsNothing);
    await run(tester, 1600);
    expect(find.text('Đã tải thêm'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Mục 24'), findsOneWidget);
  }, variant: both);

  testWidgets('leaving at any moment is safe', (tester) async {
    useSize(tester, const Size(390, 800));
    for (final wait in [0, 300, 2600]) {
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const IndicatorDemoPage(kind: IndicatorKind.home)),
      );
      if (wait > 0) await pull(tester, 350);
      await run(tester, wait);
      await tester.pumpWidget(const SizedBox());
      await run(tester, 3000);
    }
  });

  testWidgets('gallery opens every indicator and fits small screens', (tester) async {
    for (final size in const [Size(320, 560), Size(844, 390)]) {
      useSize(tester, size);
      await tester.pumpWidget(MaterialApp(
        key: UniqueKey(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: const IndicatorExampleScreen(),
      ));
      for (final kind in IndicatorKind.values) {
        await tester.scrollUntilVisible(
          find.text(kind.title),
          80,
          scrollable: find.byType(Scrollable).first,
        );
        // Found may still mean half hidden behind the edge.
        await tester.ensureVisible(find.text(kind.title));
        await run(tester, 100);
        await tester.tap(find.text(kind.title));
        await run(tester, 600);
        expect(tester.widget<IndicatorDemoPage>(find.byType(IndicatorDemoPage)).kind, kind);
        Navigator.of(tester.element(find.byType(IndicatorDemoPage))).pop();
        await run(tester, 600);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('preview goes through every phase without leaving its range', () {
    final frames = [for (var i = 0; i <= 200; i++) PullFrame.preview(i / 200)];
    for (final frame in frames) {
      for (final value in [frame.progress, frame.loop, frame.done]) {
        expect(value, inInclusiveRange(0, 1));
      }
    }
    expect(frames.any((f) => f.isLoading), isTrue);
    expect(frames.any((f) => f.done == 1), isTrue);
    expect(frames.last.progress, closeTo(0, 1e-9));
  });
}
