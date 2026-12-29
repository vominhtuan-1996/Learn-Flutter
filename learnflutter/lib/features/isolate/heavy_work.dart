import 'dart:isolate';
import 'dart:typed_data';

import 'package:learnflutter/core/services/isolate/app_isolate_handler.dart';

// Top-level functions on purpose. A closure inside a State can drag the State along, and that
// cannot be sent to an isolate.

/// Counts the primes in [from, to). Slow by design.
int countPrimes(int from, int to) {
  var count = 0;
  for (var n = from < 2 ? 2 : from; n < to; n++) {
    var isPrime = true;
    for (var divisor = 2; divisor * divisor <= n; divisor++) {
      if (n % divisor == 0) {
        isPrime = false;
        break;
      }
    }
    if (isPrime) count++;
  }
  return count;
}

Future<int> countPrimesInIsolates(int to, {required int isolates}) async {
  final counts = await Future.wait([
    for (var i = 0; i < isolates; i++) _countPart(to * i ~/ isolates, to * (i + 1) ~/ isolates),
  ]);
  return counts.fold<int>(0, (sum, count) => sum + count);
}

Future<int> _countPart(int from, int to) =>
    AppIsolateHandler().compute(() => countPrimes(from, to), debugName: 'primes $from-$to');

List<Map<String, Object>> makeRows(int count) => [
      for (var i = 0; i < count; i++) {'id': i, 'name': 'Khách hàng $i', 'isActive': i.isEven},
    ];

Future<List<Map<String, Object>>> makeRowsInIsolate(int count) =>
    AppIsolateHandler().compute(() => makeRows(count), debugName: 'rows');

/// An isolate that takes what it is sent and answers how much that was.
class DataSink {
  DataSink._(this._isolate, this._answers, this._port);

  static Future<DataSink> start() async {
    final answers = ReceivePort();
    final isolate = await Isolate.spawn(_main, answers.sendPort, debugName: 'data sink');
    final incoming = answers.asBroadcastStream();
    return DataSink._(isolate, incoming, answers).._input = await incoming.first as SendPort;
  }

  final Isolate _isolate;
  final Stream<dynamic> _answers;
  final ReceivePort _port;
  late final SendPort _input;

  static void _main(SendPort answers) {
    final input = ReceivePort();
    answers.send(input.sendPort);
    input.listen((message) => answers.send(switch (message) {
          TransferableTypedData() => message.materialize().lengthInBytes,
          Uint8List() => message.length,
          List() => message.length,
          _ => 0,
        }));
  }

  /// Sending copies [data] before it returns, on the isolate that sends.
  Future<int> send(Object data) async {
    final answer = _answers.first;
    _input.send(data);
    return await answer as int;
  }

  void close() {
    _isolate.kill(priority: Isolate.immediate);
    _port.close();
  }
}
