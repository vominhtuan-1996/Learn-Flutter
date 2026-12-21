import 'package:equatable/equatable.dart';

import '../repos/rpc_connection.dart';

class JsonRpcState extends Equatable {
  const JsonRpcState({
    this.status = RpcStatus.stopped,
    this.attempt = 0,
    this.retryIn,
    this.serverRunning = false,
    this.tick = 0,
    this.logs = const [],
  });

  final RpcStatus status;
  final int attempt;

  /// Only set while [status] is [RpcStatus.waitingRetry].
  final Duration? retryIn;
  final bool serverRunning;

  /// Last value pushed by the server's `tick` notification.
  final int tick;

  /// Newest first.
  final List<String> logs;

  JsonRpcState withConnection(RpcConnectionInfo info) => JsonRpcState(
        status: info.status,
        attempt: info.attempt,
        retryIn: info.retryIn,
        serverRunning: serverRunning,
        tick: tick,
        logs: logs,
      );

  JsonRpcState copyWith({bool? serverRunning, int? tick, List<String>? logs}) =>
      JsonRpcState(
        status: status,
        attempt: attempt,
        retryIn: retryIn,
        serverRunning: serverRunning ?? this.serverRunning,
        tick: tick ?? this.tick,
        logs: logs ?? this.logs,
      );

  @override
  List<Object?> get props =>
      [status, attempt, retryIn, serverRunning, tick, logs];
}
