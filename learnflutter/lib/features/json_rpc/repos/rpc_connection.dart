import 'dart:async';
import 'dart:math';

import 'package:json_rpc_2/error_code.dart' as rpc_error;
import 'package:json_rpc_2/json_rpc_2.dart';
import 'package:web_socket_channel/io.dart';

typedef RpcHandler = FutureOr<Object?> Function(Parameters params);

enum RpcStatus { stopped, connecting, connected, waitingRetry }

class RpcConnectionInfo {
  const RpcConnectionInfo(this.status,
      {this.attempt = 0, this.retryIn, this.error});

  final RpcStatus status;

  /// Consecutive failed or lost connections since the last good one.
  final int attempt;
  final Duration? retryIn;
  final Object? error;
}

/// The socket is down, or went down before the response arrived. In the second
/// case the server may have run the method, so calls are never re-sent here.
class RpcDisconnectedException implements Exception {
  const RpcDisconnectedException();

  @override
  String toString() => 'RPC connection is down';
}

extension SafeRpcMethods on Peer {
  /// `registerMethod` sends the stack trace of any unexpected error to the
  /// other side. This reports a plain "Internal error" and keeps the details
  /// local through [onError].
  void registerSafeMethod(String name, RpcHandler handler,
      {void Function(Object error, StackTrace stackTrace)? onError}) {
    registerMethod(name, (Parameters params) async {
      try {
        return await handler(params);
      } on RpcException {
        rethrow;
      } catch (error, stackTrace) {
        onError?.call(error, stackTrace);
        throw RpcException(rpc_error.INTERNAL_ERROR, 'Internal error');
      }
    });
  }
}

/// Keeps a JSON-RPC [Peer] alive over a WebSocket. A closed [Peer] cannot be
/// reused, so each connection gets a new one with [methods] registered again.
class RpcConnection {
  RpcConnection(
    this.uri, {
    this.methods = const {},
    this.onHandlerError,
    this.callTimeout = const Duration(seconds: 5),
    this.connectTimeout = const Duration(seconds: 5),
    this.pingInterval = const Duration(seconds: 10),
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 30),
  });

  final Uri uri;

  /// Methods the server may call on this client.
  final Map<String, RpcHandler> methods;
  final void Function(Object error, StackTrace stackTrace)? onHandlerError;
  final Duration callTimeout;
  final Duration connectTimeout;

  /// Detects dead links (e.g. Wi-Fi lost) that never send a close frame.
  final Duration pingInterval;
  final Duration baseDelay;
  final Duration maxDelay;

  final _changes = StreamController<RpcConnectionInfo>.broadcast();
  final _random = Random();
  Peer? _peer;
  Timer? _retryTimer;
  Completer<void>? _retryWait;

  // Bumped by start/stop so a loop from an earlier start ends itself.
  int _generation = 0;
  bool _running = false;

  Stream<RpcConnectionInfo> get changes => _changes.stream;

  void start() {
    if (_running) return;
    _running = true;
    unawaited(_run(++_generation));
  }

  Future<void> stop() async {
    if (!_running) return;
    _running = false;
    _generation++;
    retryNow();
    final peer = _peer;
    _peer = null;
    _emit(const RpcConnectionInfo(RpcStatus.stopped));
    await peer?.close();
  }

  Future<void> dispose() async {
    await stop();
    await _changes.close();
  }

  /// Skips the remaining backoff delay, if any.
  void retryNow() {
    _retryTimer?.cancel();
    final wait = _retryWait;
    if (wait != null && !wait.isCompleted) wait.complete();
  }

  /// Throws [RpcDisconnectedException], [TimeoutException] or [RpcException].
  Future<Object?> call(String method, [Object? params]) async {
    final peer = _peer;
    if (peer == null || peer.isClosed) throw const RpcDisconnectedException();
    try {
      // ponytail: json_rpc_2 has no cancel, so a timed-out request stays in the
      // peer until a reply or disconnect. Reconnect if timeouts pile up.
      return await peer.sendRequest(method, params).timeout(callTimeout);
    } on StateError {
      // What json_rpc_2 throws for requests pending when the peer closes.
      throw const RpcDisconnectedException();
    }
  }

  /// Exponential backoff capped at [maxDelay], with jitter in the upper half so
  /// clients do not all come back at once after a server restart.
  Duration backoff(int attempt) {
    final exponential =
        baseDelay.inMilliseconds * pow(2, min(attempt - 1, 20)).toInt();
    final capped = min(exponential, maxDelay.inMilliseconds);
    return Duration(
        milliseconds: (capped * (0.5 + _random.nextDouble() / 2)).round());
  }

  Future<void> _run(int generation) async {
    bool isStale() => generation != _generation;
    var attempt = 0;
    while (!isStale()) {
      Object? failure;
      _emit(RpcConnectionInfo(RpcStatus.connecting, attempt: attempt));
      try {
        final channel = IOWebSocketChannel.connect(uri,
            pingInterval: pingInterval, connectTimeout: connectTimeout);
        await channel.ready;
        if (isStale()) {
          await channel.sink.close();
          return;
        }
        final peer = Peer(channel.cast<String>());
        methods.forEach((name, handler) =>
            peer.registerSafeMethod(name, handler, onError: onHandlerError));
        final closed = peer.listen();
        _peer = peer;
        attempt = 0;
        _emit(const RpcConnectionInfo(RpcStatus.connected));
        await closed;
      } catch (error) {
        failure = error;
      }
      if (isStale()) return;
      _peer = null;
      attempt++;
      final delay = backoff(attempt);
      final wait = _retryWait = Completer<void>();
      _retryTimer = Timer(delay, wait.complete);
      _emit(RpcConnectionInfo(RpcStatus.waitingRetry,
          attempt: attempt, retryIn: delay, error: failure));
      await wait.future;
    }
  }

  void _emit(RpcConnectionInfo info) {
    if (!_changes.isClosed) _changes.add(info);
  }
}
