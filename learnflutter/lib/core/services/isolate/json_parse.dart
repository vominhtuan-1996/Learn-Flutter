import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show kIsWeb;

/// Hàm chuyển một phần tử JSON thô thành model, chạy BÊN TRONG Isolate.
///
/// Nên là hàm top-level/static hoặc `Model.fromJson`. Closure cũng được, nhưng mọi biến
/// nó bắt (capture) sẽ bị sao chép sang Isolate nên phải gửi được qua SendPort.
typedef JsonItemMapper<T> = T Function(dynamic item);

/// Lớp ParseJsonMessage đóng gói dữ liệu đầu vào và cổng gửi tin nhắn (SendPort) cho Isolate.
/// Nó mang chuỗi JSON thô, hàm map tuỳ chọn và kích thước lô để Isolate biết cách gửi kết quả về.
/// Cấu trúc này giúp việc trao đổi thông tin giữa các luồng xử lý trở nên tường minh (explicit) và an toàn hơn.
class ParseJsonMessage {
  final String rawJson;
  final SendPort sendPort;
  final JsonItemMapper<Object?>? mapper;
  final int batchSize;

  ParseJsonMessage(
    this.rawJson,
    this.sendPort, {
    this.mapper,
    this.batchSize = 1,
  });
}

/// Một lô phần tử đã parse (và đã map nếu có), gửi về luồng chính trong một message.
class _ParseBatch {
  final List<Object?> items;

  const _ParseBatch(this.items);
}

/// Tín hiệu kết thúc riêng: không dùng `null` vì `null` là phần tử JSON hợp lệ.
class _ParseDone {
  const _ParseDone();
}

/// Lỗi xảy ra trong Isolate, chuyển về luồng chính để stream báo lỗi thay vì treo.
class _ParseFailed {
  final String error;
  final String stackTrace;

  const _ParseFailed(this.error, this.stackTrace);
}

/// Tín hiệu quá hạn do Timer ở luồng chính tự gửi vào cổng nhận.
class _ParseTimedOut {
  const _ParseTimedOut();
}

/// Hàm parseJsonInIsolate giải mã chuỗi JSON bên trong một Isolate riêng biệt.
/// Nó map từng phần tử (nếu có [ParseJsonMessage.mapper]), gom thành lô theo
/// [ParseJsonMessage.batchSize] rồi gửi về luồng chính, cuối cùng gửi tín hiệu kết thúc.
/// Mọi lỗi (JSON hỏng, không phải mảng, mapper ném lỗi) được gửi về dưới dạng [_ParseFailed].
void parseJsonInIsolate(ParseJsonMessage message) {
  try {
    final decoded = jsonDecode(message.rawJson);
    if (decoded is! List) {
      throw FormatException(
          'Expected a JSON array, got ${decoded.runtimeType}');
    }
    final mapper = message.mapper;
    var batch = <Object?>[];
    for (final item in decoded) {
      batch.add(mapper == null ? item : mapper(item));
      if (batch.length >= message.batchSize) {
        message.sendPort.send(_ParseBatch(batch));
        batch = <Object?>[];
      }
    }
    if (batch.isNotEmpty) message.sendPort.send(_ParseBatch(batch));
    message.sendPort.send(const _ParseDone());
  } catch (error, stackTrace) {
    message.sendPort.send(_ParseFailed('$error', '$stackTrace'));
  }
}

/// Trả về Stream các phần tử của một mảng JSON, giải mã trong Isolate riêng.
///
/// Tuỳ chọn nâng cao:
/// - [mapper]: map từng phần tử thành model ngay trong Isolate (vd `Post.fromJson`),
///   giúp luồng chính nhận object đã sẵn sàng. Không có mapper thì phần tử được ép kiểu `as T`.
/// - [batchSize]: số phần tử gửi về trong mỗi message (>= 1). Tăng lên (vd 50–500) để giảm
///   chi phí truyền message khi mảng lớn; Stream vẫn phát từng phần tử.
/// - [timeout]: hạn tổng cho toàn bộ quá trình. Quá hạn thì Isolate bị kill và Stream báo
///   [TimeoutException].
/// - [debugName]: tên Isolate hiển thị trong DevTools.
///
/// Stream báo [RemoteError] khi JSON hỏng, không phải mảng, hoặc [mapper] ném lỗi.
/// Cổng nhận luôn được đóng và Isolate bị kill khi Stream kết thúc, lỗi, quá hạn hoặc bị huỷ.
/// Trên Web (không có `dart:isolate`), việc parse chạy trên luồng chính và bỏ qua [timeout].
Stream<T> parseJson<T>(
  String rawJson, {
  JsonItemMapper<T>? mapper,
  int batchSize = 1,
  Duration? timeout,
  String debugName = 'parseJson',
}) async* {
  if (batchSize < 1) {
    throw ArgumentError.value(batchSize, 'batchSize', 'must be >= 1');
  }

  if (kIsWeb) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) {
      throw FormatException(
          'Expected a JSON array, got ${decoded.runtimeType}');
    }
    for (final item in decoded) {
      yield mapper == null ? item as T : mapper(item);
    }
    return;
  }

  final receivePort = ReceivePort();
  final isolate = await Isolate.spawn(
    parseJsonInIsolate,
    ParseJsonMessage(
      rawJson,
      receivePort.sendPort,
      mapper: mapper,
      batchSize: batchSize,
    ),
    debugName: debugName,
  );
  final deadline = timeout == null
      ? null
      : Timer(timeout, () => receivePort.sendPort.send(const _ParseTimedOut()));

  try {
    await for (final message in receivePort) {
      if (message is _ParseBatch) {
        for (final item in message.items) {
          yield item as T;
        }
      } else if (message is _ParseDone) {
        break;
      } else if (message is _ParseFailed) {
        throw RemoteError(message.error, message.stackTrace);
      } else if (message is _ParseTimedOut) {
        throw TimeoutException('parseJson exceeded $timeout', timeout);
      }
    }
  } finally {
    deadline?.cancel();
    receivePort.close();
    isolate.kill(priority: Isolate.immediate);
  }
}
