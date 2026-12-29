import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:learnflutter/features/chat/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.sentAt,
  });

  final int id;
  final bool isUser;
  final String text;
  final DateTime sentAt;

  @override
  List<Object?> get props => [id, isUser, text, sentAt];
}

class ChatState extends Equatable {
  const ChatState({
    this.server,
    this.model,
    this.messages = const [],
    this.isReplying = false,
    this.error,
  });

  final Uri? server;
  final String? model;

  /// The oldest first.
  final List<ChatMessage> messages;
  final bool isReplying;
  final String? error;

  bool get isReady => server != null && model != null;

  ChatState copyWith({List<ChatMessage>? messages, bool? isReplying, String? Function()? error}) =>
      ChatState(
        server: server,
        model: model,
        messages: messages ?? this.messages,
        isReplying: isReplying ?? this.isReplying,
        error: error == null ? this.error : error(),
      );

  @override
  List<Object?> get props => [server, model, messages, isReplying, error];
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(this._prefs, this.client)
      : super(ChatState(
          server: OllamaClient.parseServer(_prefs.getString(_serverKey) ?? ''),
          model: _prefs.getString(_modelKey),
        ));

  static const _serverKey = 'chat_server';
  static const _modelKey = 'chat_model';

  final SharedPreferences _prefs;
  final OllamaClient client;
  StreamSubscription<String>? _reply;
  int _nextId = 0;

  Future<void> connect(Uri server, String model) async {
    await stop();
    emit(ChatState(server: server, model: model, messages: state.messages));
    await _prefs.setString(_serverKey, '$server');
    await _prefs.setString(_modelKey, model);
  }

  void send(String text) {
    if (text.trim().isEmpty || state.isReplying || !state.isReady) return;
    _add(isUser: true, text: text.trim());
    _ask();
  }

  /// Asks again after a failure. What came of the failed answer goes.
  void retry() {
    if (state.isReplying || !state.isReady) return;
    final lastQuestion = state.messages.lastIndexWhere((message) => message.isUser);
    if (lastQuestion < 0) return;
    emit(state.copyWith(messages: state.messages.sublist(0, lastQuestion + 1)));
    _ask();
  }

  /// Ends the answer that is coming in, and keeps what is there.
  Future<void> stop() async {
    final reply = _reply;
    _reply = null;
    if (state.isReplying) emit(state.copyWith(isReplying: false));
    await reply?.cancel();
  }

  Future<void> clear() async {
    await stop();
    emit(state.copyWith(messages: const [], error: () => null));
  }

  void _add({required bool isUser, required String text}) => emit(state.copyWith(messages: [
        ...state.messages,
        ChatMessage(id: _nextId++, isUser: isUser, text: text, sentAt: DateTime.now()),
      ]));

  void _ask() {
    emit(state.copyWith(isReplying: true, error: () => null));
    final turns = [for (final m in state.messages) (isUser: m.isUser, text: m.text)];
    _reply = client.chat(state.server!, state.model!, turns).listen(
      (piece) {
        final last = state.messages.last;
        if (last.isUser) return _add(isUser: false, text: piece);
        emit(state.copyWith(messages: [
          ...state.messages.take(state.messages.length - 1),
          ChatMessage(id: last.id, isUser: false, text: last.text + piece, sentAt: last.sentAt),
        ]));
      },
      onError: (Object error) => emit(state.copyWith(isReplying: false, error: () => '$error')),
      onDone: () => emit(state.copyWith(isReplying: false)),
      cancelOnError: true,
    );
  }

  @override
  Future<void> close() async {
    await _reply?.cancel();
    return super.close();
  }
}
