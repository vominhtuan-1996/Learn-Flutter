import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/loading/hud_screen.dart';
import 'package:learnflutter/features/loading/loader_kind_page.dart';
import 'package:learnflutter/features/loading/loading_effects_screen.dart';
import 'package:learnflutter/features/loading/loading_kind.dart';
import 'package:learnflutter/features/loading/shimmer_demo_screen.dart';
import 'package:learnflutter/features/loading/shimmer_kind_page.dart';
import 'package:learnflutter/features/loading/widgets/demo_post.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/cubit/base_loading_cubit.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/page_loading_screen.dart';
import 'package:learnflutter/shared/widgets/feedback/mt_progress_hub.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/base_shimmer_builder.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/shimmer_box.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/shimmer_loading_widget.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/text_bones.dart';

void main() {
  group('loading cubit', () {
    late BaseLoadingCubit cubit;
    setUp(() => cubit = BaseLoadingCubit());
    tearDown(() => cubit.close());
    bool isLoading() => cubit.state.isLoading ?? false;

    test('hides when the work is done and hands over the result', () async {
      final results = <dynamic>[];
      final done = cubit.showLoading(
        func: () async => 7,
        onSuccess: results.add,
        minimum: const Duration(milliseconds: 10),
      );
      expect(isLoading(), isTrue);
      await done;
      expect(isLoading(), isFalse);
      expect(results, [7]);
    });

    test('hides and reports when the work fails', () async {
      final errors = <Object>[];
      await cubit.showLoading(func: () async => throw 'offline', onFailed: errors.add);
      expect(errors, ['offline']);
      expect(isLoading(), isFalse);
    });

    test('dismissing while nothing is loading does not show it', () {
      cubit.dissmissLoading();
      expect(isLoading(), isFalse);
    });

    test('stays until the last of several jobs is done', () async {
      final long = Completer<void>();
      final first = cubit.showLoading(func: () => long.future, minimum: Duration.zero);
      await cubit.showLoading(func: () async {}, minimum: Duration.zero);
      expect(isLoading(), isTrue);
      long.complete();
      await first;
      expect(isLoading(), isFalse);
    });

    test('a dismissed job does not hide the next one', () async {
      final old = Completer<void>();
      final first = cubit.showLoading(func: () => old.future, minimum: Duration.zero);
      cubit.dissmissLoading();
      final next = Completer<void>();
      final second = cubit.showLoading(func: () => next.future, minimum: Duration.zero);
      old.complete();
      await first;
      expect(isLoading(), isTrue);
      next.complete();
      await second;
      expect(isLoading(), isFalse);
    });

    test('work that outlives the app is fine', () async {
      final work = Completer<void>();
      final job = cubit.showLoading(func: () => work.future, minimum: Duration.zero);
      await cubit.close();
      work.complete();
      await job;
    });
  });

  group('shared shimmer', () {
    testWidgets('has its size from the first frame', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Align(
            child: BaseShimmerBuilder(
              isLoading: true,
              shimmerContent: ShimmerBox.rect(width: 80, height: 40),
              child: SizedBox(),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(BaseShimmerBuilder)), const Size(80, 40));
    });

    testWidgets('works without a shimmer above', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ShimmerLoading(isLoading: true, child: Text('here'))),
      );
      expect(find.text('here'), findsOneWidget);
    });

    testWidgets('stands still with reduced motion', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: BaseShimmerList(isLoading: true, child: Text('here')),
          ),
        ),
      );
      await tester.pumpAndSettle(); // Would time out while it is moving.
    });

    testWidgets('demo switches between loading and loaded', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ShimmerDemoScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Đã tải xong'), findsNothing);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(
        find.text('Đã tải xong'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('skeleton and content have the same size', (tester) async {
    for (final width in [320.0, 390.0, 700.0]) {
      final heights = <double>{};
      for (final isSkeleton in [true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            home: SingleChildScrollView(
              child: Material(
                child: Center(
                  child: SizedBox(width: width, child: DemoPost(isSkeleton: isSkeleton)),
                ),
              ),
            ),
          ),
        );
        heights.add(tester.getSize(find.byType(DemoPost)).height);
      }
      expect(heights, hasLength(1));
    }
  });

  for (final kind in ShimmerKind.values) {
    testWidgets('${kind.name} lights up, reveals and starts over', (tester) async {
      await tester.pumpWidget(MaterialApp(home: ShimmerKindPage(kind: kind)));
      await tester.tapAt(const Offset(200, 250));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 160));
      }
      expect(find.text('Ba ngày ở Đà Lạt'), findsNothing);
      for (final reveal in RevealKind.values) {
        await tester.tap(find.text(reveal.title));
        await tester.tap(find.text('Tải xong'));
        for (var i = 0; i < 16; i++) {
          await tester.pump(const Duration(milliseconds: 80));
          expect(tester.takeException(), isNull);
        }
        expect(find.text('Ba ngày ở Đà Lạt'), findsOneWidget);
        await tester.tap(find.text('Tải lại'));
        await tester.pump();
        expect(find.text('Ba ngày ở Đà Lạt'), findsNothing);
      }
    });
  }

  test('reveals go from nothing to everything', () {
    const size = Size(300, 500);
    for (final reveal in RevealKind.values) {
      for (final (progress, isOpen) in const [(0.0, false), (1.0, true)]) {
        final path = reveal.shape(size, progress, const Offset(40, 60));
        for (var x = 7.0; x < size.width; x += 41) {
          for (var y = 7.0; y < size.height; y += 53) {
            expect(path.contains(Offset(x, y)), isOpen, reason: '${reveal.name} $progress $x $y');
          }
        }
      }
    }
  });

  for (final kind in LoaderKind.values) {
    testWidgets('${kind.name} draws the whole loop at any size', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      for (final size in const [Size(390, 844), Size(700, 320)]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: LoaderKindPage(kind: kind)));
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        }
      }
      expect(find.byType(Slider), kind.hasProgress ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('the gallery opens every effect', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoadingEffectsScreen()));
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    for (final title in [
      for (final kind in ShimmerKind.values) kind.title,
      for (final kind in RevealKind.values) kind.title,
      for (final kind in LoaderKind.values) kind.title,
    ]) {
      await tester.scrollUntilVisible(find.text(title), 150);
      await tester.ensureVisible(find.text(title));
      await settle();
      await tester.tap(find.text(title));
      await settle();
      expect(find.byType(AppBar).hitTestable(), findsOneWidget);
      expect(find.byType(LoadingEffectsScreen).hitTestable(), findsNothing);
      await tester.pageBack();
      await settle();
    }
  });

  testWidgets('loading text turns into one bar for each line', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: BaseShimmerList(
            isLoading: true,
            child: Padding(
              padding: EdgeInsets.only(left: 30),
              child: Column(children: [Text('one line'), Text('two\nlines'), Text('')]),
            ),
          ),
        ),
      ),
    );
    final bones = tester.renderObject<RenderTextBones>(find.byType(TextBones)).bones();
    expect(bones, hasLength(3));
    expect(bones.map((bone) => bone.left), everyElement(greaterThanOrEqualTo(30)));
    expect(bones[1].bottom, lessThan(bones[2].top));
  });

  testWidgets('the page says what it is loading, and how it ended', (tester) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => BaseLoadingCubit(),
        child: const MaterialApp(home: PageLoadingScreen(message: 'Đang cập nhật')),
      ),
    );
    for (final (button, seconds, result) in const [
      ('Tải 2 giây', 2, 'Xong sau 2 giây'),
      ('Tải bị lỗi', 1, 'Lỗi: Mất kết nối'),
    ]) {
      await tester.tap(find.text(button));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getSize(find.text('Đang cập nhật')).height, greaterThan(10));
      expect(find.text(button).hitTestable(), findsNothing); // Blocked meanwhile.
      await tester.pump(Duration(seconds: seconds));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(find.text('Đang cập nhật'), findsNothing);
      expect(find.text(result), findsOneWidget);
    }
  });

  testWidgets('the app HUD goes from busy to its result in one card', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HudScreen()));
    for (final (button, busy, result) in const [
      ('Gửi thành công', 'Đang gửi...', 'Đã gửi'),
      ('Gửi bị lỗi', 'Đang gửi...', 'Mất kết nối, thử lại sau'),
      ('Tải ảnh lên', 'Đang tải ảnh lên', 'Đã tải lên'),
    ]) {
      await tester.tap(find.text(button));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(busy), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump();
      expect(find.text(busy), findsNothing);
      expect(find.text(result), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(MTProgressHub.isShowing, isFalse);
    }
    await tester.tap(find.text('Tải ảnh lên'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox()); // Leaving takes the HUD along.
    expect(MTProgressHub.isShowing, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every HUD shows and goes away by itself', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HudScreen()));
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    for (final (button, shown) in const [
      ('Vòng xoay và chữ', 'Đang tải...'),
      ('Thành công', 'Đã lưu'),
      ('Lỗi', 'Mất kết nối'),
      ('Phần trăm', 'Hoàn tất'),
      ('Thông báo ngắn', 'Đã sao chép'),
    ]) {
      await tester.tap(find.text(button));
      await tester.pump();
      if (button == 'Phần trăm') await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(shown).hitTestable(), findsOneWidget, reason: button);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
    }
    await tester.tap(find.text('Phần trăm'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox()); // Leaving halfway is safe.
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });
}
