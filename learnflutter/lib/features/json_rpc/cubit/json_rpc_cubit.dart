import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:json_rpc_2/json_rpc_2.dart';
import 'package:learnflutter/core/services/talker/app_talker.dart';

import '../repos/demo_rpc_server.dart';
import '../repos/rpc_connection.dart';
import 'json_rpc_state.dart';

const int _maxLogs = 50;

class JsonRpcCubit extends Cubit<JsonRpcState> {
  JsonRpcCubit({DemoRpcServer? server, this.callTimeout = defaultCallTimeout})
      : _server = server ?? DemoRpcServer(),
        super(const JsonRpcState());

  static const Duration defaultCallTimeout = Duration(seconds: 2);

  final Duration callTimeout;
  final DemoRpcServer _server;
  RpcConnection? _connection;
  StreamSubscription<RpcConnectionInfo>? _subscription;

  Future<void> init() async {
    if (!await _startServer()) return;
    final connection = _connection = RpcConnection(
      _server.uri,
      callTimeout: callTimeout,
      methods: {
        'client.name': (_) => 'LearnFlutter',
        'tick': (params) {
          if (!isClosed) emit(state.copyWith(tick: params['count'].asInt));
          return null;
        },
      },
      onHandlerError: (error, stackTrace) =>
          AppTalker.instance.error('RPC handler failed', error, stackTrace),
    );
    _subscription = connection.changes.listen(_onConnection);
    connection.start();
  }

  Future<void> add() => _call('add', {'a': 2, 'b': 3});

  Future<void> greet() => _call('greet');

  Future<void> fail() => _call('fail');

  /// Takes longer than [callTimeout] on purpose.
  Future<void> slow() => _call('slow', {'ms': callTimeout.inMilliseconds * 2});

  Future<void> dropConnection() => _server.dropClients();

  void retryNow() => _connection?.retryNow();

  Future<void> toggleServer() async {
    if (!_server.isRunning) {
      // init() again if the very first bind failed.
      return _connection == null ? init() : _startServer().then((_) {});
    }
    await _server.stop();
    if (isClosed) return;
    emit(state.copyWith(serverRunning: false));
    _log('Server stopped');
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _connection?.dispose();
    await _server.stop();
    await super.close();
  }

  Future<bool> _startServer() async {
    try {
      await _server.start();
    } on SocketException catch (error, stackTrace) {
      AppTalker.instance.error('RPC server bind failed', error, stackTrace);
      _log('Server could not start');
      return false;
    }
    if (isClosed) {
      await _server.stop();
      return false;
    }
    emit(state.copyWith(serverRunning: true));
    _log('Server listening on ${_server.uri}');
    return true;
  }

  Future<void> _call(String method, [Object? params]) async {
    final connection = _connection;
    if (connection == null) return;
    final watch = Stopwatch()..start();
    String outcome;
    try {
      outcome = '${await connection.call(method, params)}';
    } on TimeoutException {
      outcome = 'timeout';
    } on RpcDisconnectedException {
      outcome = 'disconnected';
    } on RpcException catch (error) {
      outcome = 'error ${error.code}: ${error.message}';
    }
    _log('$method → $outcome (${watch.elapsedMilliseconds} ms)');
  }

  void _onConnection(RpcConnectionInfo info) {
    emit(state.withConnection(info));
    switch (info.status) {
      case RpcStatus.connected:
        _log('Connected');
      case RpcStatus.waitingRetry:
        _log('Connection down, retry #${info.attempt} '
            'in ${info.retryIn!.inMilliseconds} ms');
      case RpcStatus.connecting:
      case RpcStatus.stopped:
        break;
    }
  }

  void _log(String message) {
    if (isClosed) return;
    emit(
        state.copyWith(logs: [message, ...state.logs].take(_maxLogs).toList()));
  }
}
