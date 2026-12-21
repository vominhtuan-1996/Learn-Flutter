import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/services/shorebird/ota_reload_screen.dart';
import 'package:learnflutter/core/services/shorebird/ota_splash_screen.dart';
import 'package:learnflutter/core/services/shorebird/shorebird_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

class _FakeUpdater implements ShorebirdUpdater {
  Completer<UpdateStatus>? hangingCheck;
  Completer<void>? download;
  UpdateStatus status = UpdateStatus.upToDate;

  @override
  bool isAvailable = true;

  @override
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track}) =>
      hangingCheck?.future ?? Future.value(status);

  @override
  Future<void> update({UpdateTrack? track}) async {
    await download?.future;
    status = UpdateStatus.restartRequired;
  }

  @override
  Future<Patch?> readNextPatch() async => const Patch(number: 7);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeUpdater updater;
  late int opened;
  late int restarts;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    updater = _FakeUpdater();
    opened = 0;
    restarts = 0;
  });

  Future<void> start(WidgetTester tester) => tester.pumpWidget(MaterialApp(
        key: UniqueKey(),
        home: OtaSplashScreen(
          service: ShorebirdService.withDependencies(updater),
          onDone: () => opened++,
          onRestart: () async {
            restarts++;
            return true;
          },
        ),
      ));

  // Small steps, so timers started by earlier timers also run.
  Future<void> wait(WidgetTester tester, Duration duration) async {
    for (var i = 0; i < duration.inMilliseconds ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('opens the app when there is nothing new', (tester) async {
    await start(tester);
    await wait(tester, const Duration(milliseconds: 1000));
    expect(opened, 0);
    await wait(tester, const Duration(milliseconds: 500));
    expect(opened, 1);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('opens the app when the check hangs', (tester) async {
    updater.hangingCheck = Completer();
    await start(tester);
    await wait(tester, OtaSplashScreen.checkLimit * 1.1);
    expect(opened, 1);
  });

  testWidgets('opens the app when the download takes too long', (tester) async {
    updater
      ..status = UpdateStatus.outdated
      ..download = Completer();
    await start(tester);
    await wait(tester, OtaSplashScreen.checkLimit * 1.1);
    expect(opened, 0);
    expect(find.textContaining('%'), findsOneWidget);
    await wait(tester, OtaSplashScreen.downloadLimit);
    expect(opened, 1);
  });

  testWidgets('Android restarts by itself, once per patch', (tester) async {
    updater.status = UpdateStatus.outdated;
    await start(tester);
    await wait(tester, const Duration(seconds: 3));
    expect(find.byType(OtaReloadScreen), findsOneWidget);
    await wait(tester, const Duration(seconds: 2));
    expect(restarts, 1);
    expect(opened, 0);

    // Same patch still pending after the restart: open the app instead.
    await start(tester);
    await wait(tester, const Duration(seconds: 5));
    expect(restarts, 1);
    expect(opened, 1);
  });

  testWidgets('iOS asks first', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    updater.status = UpdateStatus.outdated;
    await start(tester);
    await wait(tester, const Duration(seconds: 5));
    expect(restarts, 0);
    expect(opened, 0);
    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.text('Khởi động lại'));
    await wait(tester, const Duration(seconds: 3));
    expect(restarts, 1);

    await start(tester);
    await wait(tester, const Duration(seconds: 5));
    await tester.tap(find.text('Để sau'));
    expect(opened, 1);
    debugDefaultTargetPlatformOverride = null;
  });
}
