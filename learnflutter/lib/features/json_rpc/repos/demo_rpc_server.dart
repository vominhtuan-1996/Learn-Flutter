import 'dart:async';
import 'dart:io';

import 'package:json_rpc_2/json_rpc_2.dart';
import 'package:web_socket_channel/io.dart';

import 'rpc_connection.dart';

/// In-app WebSocket server on loopback, so the demo needs no backend.
class DemoRpcServer {
  DemoRpcServer({this.tickInterval = const Duration(seconds: 1)});

  final Duration tickInterval;
  final _peers = <Peer>{};
  HttpServer? _http;
  Timer? _ticker;
  int _port = 0;
  int _tick = 0;

  bool get isRunning => _http != null;
  Uri get uri => Uri.parse('ws://127.0.0.1:$_port');

  Future<void> start() async {
    if (isRunning) return;
    // Port 0 = any free port; later starts reuse it so the client can return.
    final http = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
    _http = http;
    _port = http.port;
    http.listen(_accept);
    _ticker = Timer.periodic(tickInterval, (_) {
      _tick++;
      for (final peer in _peers) {
        if (!peer.isClosed) peer.sendNotification('tick', {'count': _tick});
      }
    });
  }

  Future<void> stop() async {
    _ticker?.cancel();
    final http = _http;
    _http = null;
    await http?.close(force: true);
    await dropClients();
  }

  /// Closes every socket but keeps listening: a network drop, for the client.
  Future<void> dropClients() async {
    final peers = _peers.toList();
    _peers.clear();
    await Future.wait(peers.map((peer) => peer.close()));
  }

  Future<void> _accept(HttpRequest request) async {
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.upgradeRequired;
      await request.response.close();
      return;
    }
    final socket = await WebSocketTransformer.upgrade(request);
    if (!isRunning) {
      await socket.close();
      return;
    }
    final peer = Peer(IOWebSocketChannel(socket).cast<String>());
    peer
      ..registerSafeMethod(
          'add', (params) => params['a'].asNum + params['b'].asNum)
      ..registerSafeMethod('slow', (params) async {
        await Future<void>.delayed(Duration(milliseconds: params['ms'].asInt));
        return 'done';
      })
      ..registerSafeMethod('fail', (_) => throw StateError('server secret'))
      // Calls back into the client while still handling the client's request.
      ..registerSafeMethod('greet', (_) async {
        final name = await peer.sendRequest('client.name');
        return 'Hello, $name';
      });
    _peers.add(peer);
    try {
      await peer.listen();
    } catch (_) {
      // A broken socket only ends this client; the client side reports it.
    } finally {
      _peers.remove(peer);
    }
  }
}
