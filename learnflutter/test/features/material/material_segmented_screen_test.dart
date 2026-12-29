import 'package:animated_segmented_tab_control/animated_segmented_tab_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/animation/widget/list_view_animation.dart';
import 'package:learnflutter/features/material/component/material_segmented/material_segmented_screen.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/cubit/base_loading_cubit.dart';

void main() {
  testWidgets('rows ease in once, and are still there on the way back', (tester) async {
    Finder rows(String label) =>
        find.descendant(of: find.byType(ListViewAnimated), matching: find.text(label));
    Future<void> run(int milliseconds) async {
      for (var i = 0; i < milliseconds; i += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(BlocProvider(
      create: (_) => BaseLoadingCubit(),
      child: const MaterialApp(home: MaterialSegmentedScreen()),
    ));
    await run(250);
    final fade = tester.widget<FadeTransition>(
        find.ancestor(of: rows('ACCOUNT').first, matching: find.byType(FadeTransition)).first);
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await run(2000);
    expect(rows('ACCOUNT'), findsNWidgets(10));

    await tester.tap(find.text('NEW').first);
    await run(2500);
    expect(rows('NEW'), findsNWidgets(10));
    await tester.fling(find.byType(TabBarView), const Offset(400, 0), 1500);
    await run(600);
    expect(rows('HOME'), findsWidgets);
    await tester.fling(find.byType(TabBarView), const Offset(400, 0), 1500);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(rows('ACCOUNT'), findsNWidgets(10));
    await run(1000);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('every option takes the tabs from end to end and back', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(BlocProvider(
      create: (_) => BaseLoadingCubit(),
      child: const MaterialApp(home: MaterialSegmentedScreen()),
    ));
    final tabs = tester.widget<SegmentedTabControl>(find.byType(SegmentedTabControl)).controller!;
    await tester.tap(find.byTooltip('Tuỳ chọn hiệu ứng'));
    await tester.pumpAndSettle();
    for (final option in [
      ...SegmentedMotion.values.map((v) => v.label),
      ...SegmentedIndicator.values.map((v) => v.label),
      ...SegmentedPageEffect.values.map((v) => v.label),
      'Bo tròn', 'Phóng to chữ đang chọn', 'Nền đổi màu theo tab', //
      'Lún sâu khi nhấn giữ', 'Rung nhẹ khi đổi tab',
      ...SegmentedSpeed.values.map((v) => v.label),
    ]) {
      await tester.ensureVisible(find.text(option));
      await tester.pump();
      await tester.tap(find.text(option));
      await tester.pump();
      for (final (index, title) in [(2, 'NEW'), (0, 'ACCOUNT')]) {
        await tester.tap(find
            .descendant(of: find.byType(SegmentedTabControl), matching: find.text(title))
            .first);
        for (var i = 0; i < 80; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull, reason: option);
        }
        expect(tabs.index, index, reason: option);
        expect(tabs.animation!.value, index, reason: option);
      }
    }
    expect(tabs.animationDuration, const Duration(milliseconds: 800));
    await tester.pumpWidget(const SizedBox());
  });
}
