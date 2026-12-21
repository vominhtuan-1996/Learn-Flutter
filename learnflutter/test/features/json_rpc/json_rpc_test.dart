import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:json_rpc_2/json_rpc_2.dart';
import 'package:learnflutter/features/json_rpc/cubit/json_rpc_cubit.dart';
import 'package:learnflutter/features/json_rpc/repos/demo_rpc_server.dart';
import 'package:learnflutter/features/json_rpc/repos/rpc_connection.dart';
import 'package:learnflutter/features/json_rpc/screens/json_rpc_screen.dart';

// Real sockets on loopback, with short delays.
void main() {
  late DemoRpcServer server;
  late RpcConnection connection;
  late StreamController<int> ticks;

  Future<RpcConnectionInfo> next(RpcStatus status) => connection.changes
      .firstWhere((info) => info.status == status)
      .timeout(const Duration(seconds: 5));

  setUp(() async {
    ticks = StreamController<int>.broadcast();
    server = DemoRpcServer(tickInterval: const Duration(milliseconds: 20));
    await server.start();
    connection = RpcConnection(
      server.uri,
      callTimeout: const Duration(milliseconds: 300),
      baseDelay: const Duration(milliseconds: 20),
      maxDelay: const Duration(milliseconds: 100),
      methods: {
        'client.name': (_) => 'tester',
        'tick': (params) => ticks.add(params['count'].asInt),
      },
    );
    final connected = next(RpcStatus.connected);
    connection.start();
    await connected;
  });

  tearDown(() async {
    await connection.dispose();
    await server.stop();
    await ticks.close();
  });

  test('calls work in both directions and notifications arrive', () async {
    expect(await connection.call('add', {'a': 2, 'b': 3}), 5);
    expect(await connection.call('greet'), 'Hello, tester');
    expect(await ticks.stream.first, greaterThan(0));
  });

  test('unexpected server errors do not leak details', () async {
    await expectLater(
      connection.call('fail'),
      throwsA(isA<RpcException>().having((e) => e.code, 'code', -32603).having(
          (e) => '${e.message} ${e.data}', 'text', isNot(contains('secret')))),
    );
  });

  test('a slow call times out and the connection stays usable', () async {
    await expectLater(
        connection.call('slow', {'ms': 600}), throwsA(isA<TimeoutException>()));
    expect(await connection.call('add', {'a': 1, 'b': 1}), 2);
  });

  test('a drop fails the pending call, then reconnects', () async {
    final pending = expectLater(connection.call('slow', {'ms': 250}),
        throwsA(isA<RpcDisconnectedException>()));
    final reconnected = next(RpcStatus.connected);
    await server.dropClients();
    await pending;
    await reconnected;
    expect(await connection.call('greet'), 'Hello, tester');
  });

  test('keeps retrying while the server is down', () async {
    final thirdRetry = connection.changes
        .firstWhere((info) => info.attempt == 3)
        .timeout(const Duration(seconds: 5));
    await server.stop();
    await thirdRetry;
    await expectLater(
        connection.call('greet'), throwsA(isA<RpcDisconnectedException>()));

    final reconnected = next(RpcStatus.connected);
    await server.start();
    await reconnected;
    expect(await connection.call('greet'), 'Hello, tester');
  });

  test('stop ends the retry loop', () async {
    final waiting = next(RpcStatus.waitingRetry);
    await server.stop();
    await waiting;
    await connection.stop();
    final later = <RpcConnectionInfo>[];
    final subscription = connection.changes.listen(later.add);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await subscription.cancel();
    expect(later, isEmpty);
  });

  test('backoff doubles up to the cap', () {
    for (final (attempt, cap) in [
      (1, 20),
      (2, 40),
      (3, 80),
      (4, 100),
      (99, 100)
    ]) {
      expect(connection.backoff(attempt).inMilliseconds,
          inInclusiveRange(cap ~/ 2, cap));
    }
  });

  testWidgets('screen shows results and recovers from a drop', (tester) async {
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      expect(finder, findsWidgets);
    }

    final cubit = JsonRpcCubit(callTimeout: const Duration(milliseconds: 200));
    await tester.runAsync(cubit.init);
    await tester.pumpWidget(MaterialApp(
        home: BlocProvider.value(value: cubit, child: const JsonRpcView())));
    await waitFor(find.widgetWithText(ListTile, 'Connected'));

    await tester.runAsync(cubit.greet);
    await waitFor(find.textContaining('Hello, LearnFlutter'));
    await tester.runAsync(cubit.slow);
    await waitFor(find.textContaining('slow → timeout'));
    await tester.runAsync(cubit.dropConnection);
    await waitFor(find.textContaining('retry #1'));
    await waitFor(find.widgetWithText(ListTile, 'Connected'));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(cubit.close);
  });
}
