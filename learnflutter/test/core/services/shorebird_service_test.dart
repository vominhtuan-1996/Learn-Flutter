import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/services/shorebird/ota_update_card.dart';
import 'package:learnflutter/core/services/shorebird/ota_reload_screen.dart';
import 'package:learnflutter/core/services/shorebird/shorebird_service.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

class _FakeUpdater implements ShorebirdUpdater {
  /// Answers for each check in order; the last one repeats.
  List<UpdateStatus> statuses = [UpdateStatus.upToDate];
  Object? checkError;
  Object? updateError;
  Completer<void>? download;
  int checks = 0;
  int updates = 0;

  @override
  bool isAvailable = true;

  @override
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track}) async {
    checks++;
    if (checkError != null) throw checkError!;
    return statuses.length > 1 ? statuses.removeAt(0) : statuses.single;
  }

  @override
  Future<void> update({UpdateTrack? track}) async {
    updates++;
    await download?.future;
    if (updateError != null) throw updateError!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const updateFailure = UpdateException(
      message: 'offline', reason: UpdateFailureReason.downloadFailed);
  late _FakeUpdater updater;
  late DateTime now;
  late ShorebirdService service;

  setUp(() {
    updater = _FakeUpdater();
    now = DateTime(2026);
    service = ShorebirdService.withDependencies(updater,
        now: () => now, pollInterval: const Duration(milliseconds: 5));
  });

  test('does nothing without the Shorebird engine', () async {
    updater.isAvailable = false;
    expect(await service.checkUpdate(force: true), OtaResult.unavailable);
    expect(updater.checks, 0);
  });

  test('downloads an available patch and reports each phase', () async {
    final phases = <OtaPhase>[];
    service.phase.addListener(() => phases.add(service.phase.value));
    updater.statuses = [UpdateStatus.outdated, UpdateStatus.restartRequired];
    expect(await service.checkUpdate(), OtaResult.readyToRestart);
    expect(updater.updates, 1);
    expect(phases, [OtaPhase.downloading, OtaPhase.ready]);
  });

  test('waits when the engine is still downloading the same patch', () async {
    updater.statuses = [
      UpdateStatus.outdated,
      UpdateStatus.outdated,
      UpdateStatus.outdated,
      UpdateStatus.restartRequired,
    ];
    expect(await service.checkUpdate(), OtaResult.readyToRestart);
    expect(updater.updates, 1);
    expect(updater.checks, 4);
  });

  test('reports a patch downloaded earlier without downloading again',
      () async {
    updater.statuses = [UpdateStatus.restartRequired];
    expect(await service.checkUpdate(), OtaResult.readyToRestart);
    expect(updater.updates, 0);
  });

  test('skips checks within the interval unless forced', () async {
    expect(await service.checkUpdate(), OtaResult.upToDate);
    expect(await service.checkUpdate(), OtaResult.skipped);
    expect(await service.checkUpdate(force: true), OtaResult.upToDate);
    now = now.add(ShorebirdService.minCheckInterval);
    expect(await service.checkUpdate(), OtaResult.upToDate);
    expect(updater.checks, 3);
  });

  test('a failure does not start the interval', () async {
    updater.checkError = Exception('offline');
    expect(await service.checkUpdate(), OtaResult.failed);
    updater.checkError = null;
    expect(await service.checkUpdate(), OtaResult.upToDate);

    updater
      ..statuses = [UpdateStatus.outdated]
      ..updateError = updateFailure;
    expect(await service.checkUpdate(force: true), OtaResult.failed);
    expect(service.phase.value, OtaPhase.idle);
  });

  test('accepts a patch the engine installed first', () async {
    updater
      ..statuses = [UpdateStatus.outdated, UpdateStatus.restartRequired]
      ..updateError = updateFailure;
    expect(await service.checkUpdate(), OtaResult.readyToRestart);
  });

  test('concurrent calls share one download', () async {
    updater
      ..statuses = [UpdateStatus.outdated, UpdateStatus.restartRequired]
      ..download = Completer<void>();
    final first = service.checkUpdate();
    final second = service.checkUpdate(force: true);
    updater.download!.complete();
    expect(await first, OtaResult.readyToRestart);
    expect(await second, OtaResult.readyToRestart);
    expect(updater.updates, 1);
  });

  group('update card', () {
    late ValueNotifier<OtaPhase> phase;
    late int restarts;

    Future<void> open(WidgetTester tester) async {
      phase = ValueNotifier(OtaPhase.downloading);
      restarts = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showOtaUpdateCard(context, phase: phase, onRestart: () async {
                restarts++;
                return false;
              }),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    int percent(WidgetTester tester) => int.parse(tester
        .widget<Text>(find.textContaining('%'))
        .data!
        .replaceAll('%', ''));

    testWidgets('holds below 100% until the patch is really ready',
        (tester) async {
      await open(tester);
      final early = percent(tester);
      expect(early, greaterThan(0));
      await tester.pump(const Duration(minutes: 2));
      expect(percent(tester), inInclusiveRange(early, 90));
      expect(find.text('Khởi động lại'), findsNothing);

      phase.value = OtaPhase.ready;
      await tester.pumpAndSettle();
      expect(percent(tester), 100);
      expect(find.text('Khởi động lại'), findsOneWidget);
    });

    testWidgets('closes when the download fails', (tester) async {
      await open(tester);
      expect(find.byType(OtaUpdateCard), findsOneWidget);
      phase.value = OtaPhase.idle;
      await tester.pumpAndSettle();
      expect(find.byType(OtaUpdateCard), findsNothing);
    });

    testWidgets('plays the reload animation, then explains the manual way',
        (tester) async {
      await open(tester);
      phase.value = OtaPhase.ready;
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khởi động lại'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(restarts, 0);
      await tester.pump(OtaReloadScreen.duration);
      await tester.pump();
      expect(restarts, 1);
      expect(find.textContaining('đóng hẳn ứng dụng'), findsOneWidget);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(find.byType(OtaReloadScreen), findsNothing);
    });
  });
}
