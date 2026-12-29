import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/isolate/freeze_tab.dart';
import 'package:learnflutter/features/isolate/heavy_work.dart';
import 'package:learnflutter/features/isolate/isolate_screen.dart';
import 'package:learnflutter/features/isolate/pi_worker_cubit.dart';
import 'package:learnflutter/features/isolate/transfer_tab.dart';

void main() {
  test('counts the same primes, however the work is divided', () async {
    expect(countPrimes(0, 100), 25);
    expect(await countPrimesInIsolates(10007, isolates: 1), countPrimes(0, 10007));
    expect(await countPrimesInIsolates(10007, isolates: 4), countPrimes(0, 10007));
  });

  test('every kind of data arrives whole', () async {
    final sink = await DataSink.start();
    addTearDown(sink.close);
    expect(await sink.send(makeRows(10)), 10);
    expect(await sink.send(Uint8List(1000)), 1000);
    expect(await sink.send(TransferableTypedData.fromList([Uint8List(1000)])), 1000);
  });

  group('pi worker', () {
    late PiWorkerCubit cubit;
    setUp(() => cubit = PiWorkerCubit());
    tearDown(() => cubit.close());

    test('gets close to pi, pauses and goes on', () async {
      await cubit.start();
      await cubit.stream.firstWhere((state) => state.samples > 0);
      expect(cubit.state.pi, closeTo(3.14, 0.1));

      cubit.pause();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final paused = cubit.state.samples;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(cubit.state.samples, paused);

      cubit.resume();
      await cubit.stream.firstWhere((state) => state.samples > paused);
    });

    test('dies alone, and can be started again', () async {
      await cubit.start();
      await cubit.stream.firstWhere((state) => state.samples > 0);
      cubit.fail();
      final failed = await cubit.stream.firstWhere((state) => state.status == PiStatus.failed);
      expect(failed.error, contains('Lỗi thử'));
      await cubit.start();
      await cubit.stream.firstWhere((state) => state.samples > 0);
      expect(cubit.state.status, PiStatus.running);
    });

    test('can be stopped before it is there', () async {
      final starting = cubit.start();
      cubit.stop();
      await starting;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(cubit.state, const PiState());
    });
  });

  /// Taps and waits for real isolates, which the fake clock of the test does not know.
  Future<void> run(WidgetTester tester, String title) async {
    await tester.tap(find.byTooltip('Chạy: $title'));
    for (var i = 0; i < 100 && find.textContaining('màn hình đứng').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.textContaining('màn hình đứng'), findsOneWidget, reason: title);
  }

  testWidgets('measures work from inside a State', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: FreezeTab(limit: 1000))));
    await run(tester, 'Chia cho 4 isolate');
    expect(find.text('Kết quả: 168 số nguyên tố'), findsOneWidget);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: TransferTab(rows: 10, megabytes: 1))));
    await run(tester, 'Gửi 10 Map');
  });

  testWidgets('shows three tabs in the theme of the app, with a way back', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      return TextButton(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const IsolateScreen())),
        child: const Text('open'),
      );
    })));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(BackButton), findsOneWidget);
    for (final (tab, content) in [('Chạy mãi', 'Bắt đầu'), ('Truyền dữ liệu', 'Gửi 200000 Map')]) {
      await tester.tap(find.text(tab));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(content), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
