import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// What went wrong, in words for the user.
class ChatException implements Exception {
  const ChatException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef ChatTurn = ({bool isUser, String text});

/// The API of an Ollama server: https://github.com/ollama/ollama/blob/main/docs/api.md
class OllamaClient {
  OllamaClient({http.Client Function()? newClient}) : _newClient = newClient ?? _defaultClient;

  final http.Client Function() _newClient;

  static http.Client _defaultClient() =>
      IOClient(HttpClient()..connectionTimeout = const Duration(seconds: 10));

  /// Accepts what people type, such as `192.168.1.5:11434/`. Null if that cannot be a server.
  static Uri? parseServer(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed.contains('://') ? trimmed : 'http://$trimmed');
    if (uri == null || uri.host.isEmpty || !{'http', 'https'}.contains(uri.scheme)) return null;
    return Uri(scheme: uri.scheme, host: uri.host, port: uri.port);
  }

  Future<List<String>> models(Uri server) => _guard((client) async {
        final response =
            await client.get(server.resolve('/api/tags')).timeout(const Duration(seconds: 15));
        _check(response.statusCode, response.body);
        final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
        return [for (final model in body['models'] as List) model['name'] as String];
      });

  /// The answer to the last of [turns], piece by piece. Canceling the subscription hangs up, so
  /// that the server stops as well.
  Stream<String> chat(Uri server, String model, List<ChatTurn> turns) {
    final client = _newClient();
    // Not async*: canceling that waits for the next piece before it hangs up.
    late final StreamController<String> pieces;
    pieces = StreamController(
      onListen: () async {
        try {
          await _read(client, server, model, turns, pieces);
        } on Object catch (e) {
          if (pieces.hasListener) pieces.addError(_explain(e));
        } finally {
          client.close();
          unawaited(pieces.close());
        }
      },
      onCancel: client.close,
    );
    return pieces.stream;
  }

  Future<void> _read(
    http.Client client,
    Uri server,
    String model,
    List<ChatTurn> turns,
    StreamController<String> pieces,
  ) async {
    final request = http.Request('POST', server.resolve('/api/chat'))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({
        'model': model,
        'messages': [
          for (final turn in turns)
            {'role': turn.isUser ? 'user' : 'assistant', 'content': turn.text},
        ],
      });
    // Long: the server may have to load the model first.
    final response = await client.send(request).timeout(const Duration(minutes: 2));
    if (response.statusCode != 200) {
      _check(response.statusCode, await response.stream.bytesToString());
    }
    final lines = response.stream
        .timeout(const Duration(minutes: 2))
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      if (!pieces.hasListener) return;
      if (line.trim().isEmpty) continue;
      final part = jsonDecode(line) as Map;
      if (part['error'] case final error?) throw ChatException('Máy chủ báo lỗi: $error');
      final text = part['message']?['content'] as String? ?? '';
      if (text.isNotEmpty) pieces.add(text);
      if (part['done'] == true) return;
    }
    throw const ChatException('Mất kết nối khi đang trả lời');
  }

  Future<T> _guard<T>(Future<T> Function(http.Client client) work) async {
    final client = _newClient();
    try {
      return await work(client);
    } on Object catch (e) {
      throw _explain(e);
    } finally {
      client.close();
    }
  }

  static void _check(int status, String body) {
    if (status == 200) return;
    String? reason;
    try {
      reason = (jsonDecode(body) as Map)['error'] as String?;
    } catch (_) {
      // Not from Ollama; the status says enough.
    }
    throw ChatException('Máy chủ báo lỗi $status${reason == null ? '' : ': $reason'}');
  }

  static ChatException _explain(Object error) => switch (error) {
        ChatException() => error,
        // SocketException, a refused or broken connection, a timeout.
        IOException() || http.ClientException() => const ChatException(
            'Không kết nối được máy chủ. Kiểm tra địa chỉ và mạng, hai máy phải cùng mạng.'),
        TimeoutException() => const ChatException('Máy chủ không trả lời, thử lại sau'),
        _ => const ChatException('Máy chủ trả về dữ liệu lạ, có đúng là Ollama không?'),
      };
}
