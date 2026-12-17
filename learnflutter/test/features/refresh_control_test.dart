import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/utils/device_dimension.dart';
import 'package:learnflutter/features/drop_refresh_control/drop_refresh_screen.dart';
import 'package:learnflutter/features/smart_refresh/smart_refresh_screen.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        DeviceDimension().initValue(context); // The app does this at its root.
        return screen;
      }),
    ));
  }

  /// Lets [time] pass in frames: spinners never settle.
  Future<void> run(WidgetTester tester, Duration time) async {
    for (var t = Duration.zero; t < time; t += const Duration(milliseconds: 50)) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
  }

  Future<void> pull(WidgetTester tester, Finder on, [double distance = 300]) async {
    final gesture = await tester.startGesture(tester.getCenter(on));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, distance / 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pump();
  }

  group('Drop refresh', () {
    testWidgets('a long pull refreshes, a short one does not', (tester) async {
      await pump(tester, const DropRefreshScreen());
      expect(find.text('Tin số 20'), findsOneWidget);
      await pull(tester, find.byType(CustomScrollView), 60);
      await run(tester, const Duration(seconds: 3));
      expect(find.text('Tin số 23'), findsNothing);

      await pull(tester, find.byType(CustomScrollView));
      await run(tester, const Duration(milliseconds: 500));
      expect(find.bySemanticsLabel('Đang làm mới'), findsOneWidget);
      await run(tester, const Duration(seconds: 3));
      expect(find.text('Tin số 23'), findsOneWidget);
      await tester.pumpAndSettle(); // Nothing keeps animating afterwards.
    });

    testWidgets('an error is shown, does not escape, and the next pull works', (tester) async {
      await pump(tester, const DropRefreshScreen());
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await pull(tester, find.byType(CustomScrollView));
      await run(tester, const Duration(milliseconds: 2400));
      expect(find.bySemanticsLabel('Làm mới thất bại'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Tin số 20'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await pull(tester, find.byType(CustomScrollView));
      await run(tester, const Duration(seconds: 4));
      expect(find.text('Tin số 23'), findsOneWidget);
    });

    testWidgets('closing the screen at any moment is safe', (tester) async {
      await pump(tester, const DropRefreshScreen());
      await tester.pumpWidget(const SizedBox());
      await pump(tester, const DropRefreshScreen());
      await pull(tester, find.byType(CustomScrollView));
      await run(tester, const Duration(milliseconds: 300));
      await tester.pumpWidget(const SizedBox());
      await run(tester, const Duration(seconds: 3));
    });
  });

  group('Refresh control', () {
    // The two platforms scroll differently past the edges.
    const both = TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android});

    Future<void> open(WidgetTester tester) async {
      await pump(tester, const SmartRefreshScreen());
      await run(tester, const Duration(milliseconds: 1200));
      expect(find.text('Bản cập nhật thứ 1'), findsWidgets);
    }

    for (final style in ['Cổ điển', 'Giọt nước', 'Material', 'Bezier']) {
      testWidgets('$style header refreshes and recovers from an error', (tester) async {
        await open(tester);
        await tester.tap(find.text(style));
        await run(tester, const Duration(milliseconds: 300));

        await tester.tap(find.text('Lỗi'));
        await run(tester, const Duration(milliseconds: 300));
        await pull(tester, find.text('Mục 5'));
        await run(tester, const Duration(seconds: 4));
        expect(find.text('Bản cập nhật thứ 1'), findsWidgets);

        await tester.tap(find.text('Thành công'));
        await run(tester, const Duration(milliseconds: 300));
        await pull(tester, find.text('Mục 5'));
        await run(tester, const Duration(seconds: 4));
        expect(find.text('Bản cập nhật thứ 2'), findsWidgets);
        await tester.pumpWidget(const SizedBox());
      }, variant: both);
    }

    testWidgets('classic header says what it is doing', (tester) async {
      await open(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.text('Mục 5')));
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(0, 25));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.text('Thả ra để làm mới'), findsOneWidget);
      await gesture.up();
      await run(tester, const Duration(milliseconds: 500));
      expect(find.text('Đang làm mới...'), findsOneWidget);
      await run(tester, const Duration(milliseconds: 800));
      expect(find.text('Đã làm mới'), findsOneWidget);
      await run(tester, const Duration(seconds: 2));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('loads every page, then says there is no more', (tester) async {
      await open(tester);
      for (var i = 0; i < 8; i++) {
        await tester.flingFrom(const Offset(195, 600), const Offset(0, -400), 2500);
        await run(tester, const Duration(milliseconds: 2500));
      }
      expect(find.text('Mục 36'), findsOneWidget);
      expect(find.text('Đã hết dữ liệu'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, variant: both);

    testWidgets('switching header or closing mid-refresh is safe', (tester) async {
      await open(tester);
      await pull(tester, find.text('Mục 5'));
      await run(tester, const Duration(milliseconds: 300));
      await tester.tap(find.text('Giọt nước'));
      await run(tester, const Duration(seconds: 2));
      await pull(tester, find.text('Mục 5'));
      await run(tester, const Duration(milliseconds: 300));
      await tester.pumpWidget(const SizedBox());
      await run(tester, const Duration(seconds: 2));
    });
  });
}
