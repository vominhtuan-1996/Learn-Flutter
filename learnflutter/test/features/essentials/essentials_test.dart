import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/services/talker/app_talker.dart';
import 'package:learnflutter/core/services/talker/global_error_handlers.dart';
import 'package:learnflutter/features/adaptive_layout/adaptive_layout_screen.dart';
import 'package:learnflutter/features/form_validation/main_form_valid.dart';
import 'package:learnflutter/features/loadmore/page/pullup_loadmore_warpper_page.dart';
import 'package:learnflutter/features/modern_widgets/modern_widgets_screen.dart';
import 'package:learnflutter/features/native_bridge/libc.dart';
import 'package:learnflutter/features/offline_notes/offline_notes_cubit.dart';
import 'package:learnflutter/features/product_search/product_search_bloc.dart';
import 'package:learnflutter/features/router_demo/router_demo_screen.dart';
import 'package:learnflutter/features/rx_dart/rx_dart_test_screen.dart';
import 'package:learnflutter/features/security_demo/certificate_pin.dart';
import 'package:learnflutter/shared/widgets/routes/route.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repository implements ProductRepository {
  final asked = <String>[];
  final answers = <String, Completer<List<String>>>{};

  @override
  Future<List<String>> search(String query) {
    asked.add(query);
    return (answers[query] = Completer()).future;
  }
}

void main() {
  group('router demo', () {
    testWidgets('opens a deep link, and back goes up before it leaves', (tester) async {
      await tester.pumpWidget(MaterialApp(
        onGenerateRoute: (settings) => settings.name == '/'
            ? MaterialPageRoute(builder: (_) => const Text('app home'))
            : Routes.generateRoute(settings),
      ));
      final app = tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(app.pushNamed('learnflutter://open/router/product/3'));
      await tester.pumpAndSettle();
      expect(find.text('Sản phẩm 3'), findsWidgets);
      expect(find.text('Đường dẫn: /product/3'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('go_router'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('app home'), findsOneWidget);
    });

    testWidgets('is not led astray by the link that started the app', (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = 'learnflutter://open/router/product/3';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(const MaterialApp(
        initialRoute: '/',
        home: RouterDemoScreen(initialLocation: '/product/4'),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Đường dẫn: /product/4'), findsOneWidget);
    });

    testWidgets('guards the account and turns bad links away', (tester) async {
      await tester
          .pumpWidget(const MaterialApp(home: RouterDemoScreen(initialLocation: '/product/abc')));
      await tester.pumpAndSettle();
      expect(find.text('Sản phẩm 1'), findsOneWidget);
      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng nhập thử'));
      await tester.pumpAndSettle();
      expect(find.text('Đăng xuất'), findsOneWidget);
    });
  });

  group('offline notes', () {
    late StreamController<bool> online;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      online = StreamController<bool>();
    });

    test('keeps notes while offline, across restarts, and sends them in order', () async {
      final prefs = await SharedPreferences.getInstance();
      final sent = <String>[];
      final first = OfflineNotesCubit(
          prefs: prefs, online: online.stream, send: (note) async => sent.add(note.text));
      await first.add('một');
      await first.add('hai');
      await first.add('  ');
      expect(sent, isEmpty);
      await first.close();

      final again = StreamController<bool>();
      final second = OfflineNotesCubit(
          prefs: prefs, online: again.stream, send: (note) async => sent.add(note.text));
      expect(second.state.waiting, 2);
      again.add(true);
      await pumpEventQueue();
      expect(sent, ['một', 'hai']);
      expect(second.state.waiting, 0);
      await second.close();
    });

    test('a failed send keeps the note; it is tried again later', () async {
      var isDown = true;
      final cubit = OfflineNotesCubit(
        prefs: await SharedPreferences.getInstance(),
        online: online.stream,
        send: (_) async => isDown ? throw Exception('down') : null,
      );
      online.add(true);
      await cubit.add('một');
      expect(cubit.state.waiting, 1);
      expect(cubit.state.isSyncing, isFalse);
      isDown = false;
      await cubit.sync();
      expect(cubit.state.waiting, 0);
      await cubit.close();
    });
  });

  test('search waits for a pause and ignores answers to old questions', () async {
    final repository = _Repository();
    final bloc = ProductSearchBloc(repository);
    Future<void> pause() => Future.delayed(const Duration(milliseconds: 350));
    bloc
      ..add(const QueryChanged('á'))
      ..add(const QueryChanged('áo'));
    await pause();
    expect(repository.asked, ['áo']);
    bloc.add(const QueryChanged('áo k'));
    await pause();
    repository.answers['áo k']!.complete(['Áo khoác']);
    await pumpEventQueue();
    repository.answers['áo']!.complete(['Áo khoác', 'Áo thun']);
    await pumpEventQueue();
    expect(bloc.state.results, ['Áo khoác']);
    await bloc.close();
  });

  test('C sorts and frees', () {
    expect(Libc.sorted([200, 3, 77, 0, 255]), [0, 3, 77, 200, 255]);
    expect(Libc.sorted([]), isEmpty);
    expect(Libc.getpid(), greaterThan(0));
  });

  test('fingerprint is the SHA-256 of the certificate', () {
    expect(fingerprintOf('abc'.codeUnits),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
  });

  testWidgets('modern widgets work, light and dark', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ModernWidgetsScreen()));
    await tester.tap(find.byTooltip('Đổi sáng/tối'));
    await tester.pumpAndSettle();
    final icon = tester.widget<Icon>(find.byIcon(Icons.check_circle));
    expect(icon.color, StatusColors.dark.success);
    await tester.enterText(find.byType(TextField), 'đà');
    await tester.pumpAndSettle();
    expect(find.text('Đà Lạt'), findsOneWidget);
    await tester.tap(find.text('Đà Lạt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bật/tắt chú thích'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nổi trên mọi thứ'), findsOneWidget);
    await tester.tap(find.text('Chạm để mở rộng thành trang'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one pane or two, driven by the keyboard', (tester) async {
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800);
    await tester.pumpWidget(const MaterialApp(home: AdaptiveLayoutScreen()));
    expect(find.text('Một khung'), findsOneWidget);
    tester.view.physicalSize = const Size(1000, 800);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(find.text('Nội dung thư 2'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(find.text('Nội dung thư 6'), findsOneWidget);
  });

  testWidgets('RxDart operators show what they emit', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RxDartScreen()));
    await tester.tap(find.text('Phát số'));
    await tester.tap(find.text('Phát số'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(find.text('A2'), findsOneWidget); // combineLatest
    expect(find.text('A0'), findsOneWidget); // zip still waits for a letter
    expect(find.text('3'), findsOneWidget); // scan: 0 + 1 + 2
  });

  testWidgets('older demos that are in the catalog again open', (tester) async {
    for (final page in [FormValidationDemo(), const PullUpLoadMorePage()]) {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: '$page');
    }
  });

  testWidgets('errors that nobody caught end up in the log', (tester) async {
    final before = (FlutterError.onError, tester.platformDispatcher.onError);
    installGlobalErrorHandlers();
    final handled = tester.platformDispatcher.onError!(StateError('lost'), StackTrace.current);
    FlutterError.onError = before.$1;
    tester.platformDispatcher.onError = before.$2;
    expect(handled, isTrue);
    expect(AppTalker.instance.history.any((e) => '${e.error ?? e.exception}'.contains('lost')),
        isTrue);
  });
}
