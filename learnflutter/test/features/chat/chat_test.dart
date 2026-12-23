import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:learnflutter/features/chat/chat_cubit.dart';
import 'package:learnflutter/features/chat/chat_screen.dart';
import 'package:learnflutter/features/chat/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<int> _part(String text, {bool isDone = false}) => utf8.encode('${jsonEncode({
          'message': {'content': text},
          'done': isDone
        })}\n');

/// A server that answers each question with the next of [replies].
class _Server {
  final requests = <Map>[];
  final replies = <Stream<List<int>> Function()>[];

  late final client = OllamaClient(
    newClient: () => MockClient.streaming((request, body) async {
      if (request.url.path == '/api/tags') {
        return http.StreamedResponse(
            Stream.value(utf8.encode('{"models":[{"name":"llama3.2"}]}')), 200);
      }
      requests.add(jsonDecode(await body.bytesToString()) as Map);
      return http.StreamedResponse(replies.removeAt(0)(), 200);
    }),
  );
}

void main() {
  test('reads addresses the way people type them', () {
    expect('${OllamaClient.parseServer(' 192.168.1.5:11434/ ')}', 'http://192.168.1.5:11434');
    expect('${OllamaClient.parseServer('https://ai.example.com/api')}', 'https://ai.example.com');
    expect(OllamaClient.parseServer(''), isNull);
    expect(OllamaClient.parseServer('ftp://host'), isNull);
  });

  group('conversation', () {
    late _Server server;
    late ChatCubit cubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues(
          {'chat_server': 'http://host:11434', 'chat_model': 'llama3.2'});
      server = _Server();
      cubit = ChatCubit(await SharedPreferences.getInstance(), server.client);
    });
    tearDown(() => cubit.close());

    test('puts the pieces together, even when a letter is cut in two', () async {
      final bytes = [..._part('Xin '), ..._part('chào ạ', isDone: true)];
      server.replies.add(() => Stream.fromIterable([
            for (final byte in bytes) [byte]
          ]));
      cubit.send('Chào');
      await pumpEventQueue();
      expect(cubit.state.messages.map((m) => m.text), ['Chào', 'Xin chào ạ']);
      expect(cubit.state.isReplying, isFalse);
    });

    test('sends what was said before', () async {
      server.replies
        ..add(() => Stream.value(_part('Một', isDone: true)))
        ..add(() => Stream.value(_part('Hai', isDone: true)));
      cubit.send('1?');
      await pumpEventQueue();
      cubit.send('2?');
      await pumpEventQueue();
      expect(server.requests.last['messages'], [
        {'role': 'user', 'content': '1?'},
        {'role': 'assistant', 'content': 'Một'},
        {'role': 'user', 'content': '2?'},
      ]);
    });

    test('a broken answer can be asked for again', () async {
      server.replies
        ..add(() async* {
          yield _part('Nửa');
          throw const SocketException('gone');
        })
        ..add(() => Stream.value(_part('Trọn vẹn', isDone: true)));
      cubit.send('Hỏi');
      await pumpEventQueue();
      expect(cubit.state.error, contains('Không kết nối được'));
      expect(cubit.state.isReplying, isFalse);
      cubit.retry();
      await pumpEventQueue();
      expect(cubit.state.error, isNull);
      expect(cubit.state.messages.map((m) => m.text), ['Hỏi', 'Trọn vẹn']);
    });

    test('stops, and keeps what was written', () async {
      final reply = StreamController<List<int>>();
      server.replies.add(() => reply.stream);
      cubit.send('Kể chuyện');
      reply.add(_part('Ngày xưa'));
      await pumpEventQueue();
      expect(cubit.state.isReplying, isTrue);
      cubit.send('Chen ngang'); // One question at a time.
      await cubit.stop();
      expect(cubit.state.isReplying, isFalse);
      expect(cubit.state.messages.map((m) => m.text), ['Kể chuyện', 'Ngày xưa']);
    });
  });

  testWidgets('connects, asks and shows the answer', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final server = _Server();
    server.replies.add(() => Stream.value(_part('Trời nắng', isDone: true)));
    await tester.pumpWidget(MaterialApp(home: ChatScreen(client: server.client)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kết nối máy chủ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tìm model'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Địa chỉ không đúng'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'host:11434');
    await tester.tap(find.text('Tìm model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('llama3.2'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Thời tiết?');
    await tester.pump();
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Trời nắng', findRichText: true), findsOneWidget);
    expect(find.textContaining('Thời tiết?', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
