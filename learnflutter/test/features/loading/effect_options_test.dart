import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/loading/loader_kind_page.dart';
import 'package:learnflutter/features/loading/loading_kind.dart';
import 'package:learnflutter/features/loading/shimmer_kind_page.dart';
import 'package:learnflutter/features/loading/widgets/effect_options.dart';
import 'package:learnflutter/features/loading/widgets/loader_paints.dart';
import 'package:learnflutter/features/loading/widgets/loop_builder.dart';

void main() {
  testWidgets('the loop follows speed, pause and direction', (tester) async {
    late Animation<double> loop;
    Future<void> show({double speed = 1, bool isPaused = false, bool isReversed = false}) =>
        tester.pumpWidget(MaterialApp(
          home: LoopBuilder(
            speed: speed,
            isPaused: isPaused,
            isReversed: isReversed,
            builder: (_, value) {
              loop = value;
              return const SizedBox();
            },
          ),
        ));
    Future<double> moved() async {
      await tester.pump();
      final from = loop.value;
      await tester.pump(const Duration(milliseconds: 300));
      return loop.value - from;
    }

    await show();
    expect(await moved(), closeTo(0.1, 0.001));
    final before = loop.value;
    await show(speed: 2);
    expect(loop.value, closeTo(before, 0.001)); // No jump.
    expect(await moved(), closeTo(0.2, 0.001));
    await show(isReversed: true);
    expect(await moved(), closeTo(-0.1, 0.001));
    await show(isPaused: true);
    expect(await moved(), 0);
    await show();
    expect(await moved(), closeTo(0.1, 0.001));
  });

  testWidgets('loader options change the loader and can be reset', (tester) async {
    await tester.pumpWidget(MaterialApp(home: LoaderKindPage.of(LoaderKind.atom)));
    final full = tester.getSize(find.byType(LoaderView));
    await tester.tap(find.byTooltip('Tuỳ chọn nâng cao'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Hiện trong'), findsNothing);
    await tester.tap(find.text('Tạm dừng'));
    await tester.tap(find.text('Cam'));
    await tester.tap(find.byType(Slider).last); // The middle: 60%.
    await tester.pump();
    expect(tester.widget<LoopBuilder>(find.byType(LoopBuilder)).isPaused, isTrue);
    expect(tester.widget<Tinted>(find.byType(Tinted)).tint, isNotNull);
    expect(tester.getSize(find.byType(LoaderView)).width, closeTo(full.width * 0.6, 0.5));
    await tester.tap(find.text('Đặt lại'));
    await tester.pump();
    expect(tester.getSize(find.byType(LoaderView)), full);
    expect(tester.widget<Tinted>(find.byType(Tinted)).tint, isNull);
    await tester.pumpWidget(const SizedBox()); // Leaving with the sheet open is safe.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the sheet fits a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: const ShimmerKindPage(kind: ShimmerKind.sweep),
    ));
    await tester.tap(find.byTooltip('Tuỳ chọn nâng cao'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Hiện trong'), findsOneWidget);
    expect(find.text('Kích thước'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
