import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:flutter_chat_ui/flutter_chat_ui.dart' hide ChatState;
import 'package:intl/intl.dart';
import 'package:learnflutter/features/chat/chat_cubit.dart';
import 'package:learnflutter/features/chat/chat_server_sheet.dart';
import 'package:learnflutter/features/chat/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Chat with a model on an Ollama server. The answer appears while it is written.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.client});

  final OllamaClient? client;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _prefs = SharedPreferences.getInstance();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _prefs,
        builder: (_, snapshot) => switch (snapshot.data) {
          null => const Scaffold(body: Center(child: CircularProgressIndicator())),
          final prefs => BlocProvider(
              create: (_) => ChatCubit(prefs, widget.client ?? OllamaClient()),
              child: const _ChatView(),
            ),
        },
      );
}

class _ChatView extends StatelessWidget {
  const _ChatView();

  static const _user = types.User(id: 'user');
  static const _bot = types.User(id: 'bot', firstName: 'AI');

  Future<void> _copy(BuildContext context, types.Message message) async {
    if (message is! types.TextMessage) return;
    await Clipboard.setData(ClipboardData(text: message.text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Đã sao chép')));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    return BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Column(
            children: [
              const Text('Trò chuyện với AI'),
              if (state.isReady) Text(state.model!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          actions: [
            if (state.messages.isNotEmpty)
              IconButton(
                tooltip: 'Cuộc trò chuyện mới',
                onPressed: cubit.clear,
                icon: const Icon(Icons.add_comment_outlined),
              ),
            IconButton(
              tooltip: 'Máy chủ AI',
              onPressed: () => showChatServerSheet(context, cubit),
              icon: const Icon(Icons.dns_outlined),
            ),
          ],
        ),
        body: Chat(
          user: _user,
          messages: [
            for (final message in state.messages.reversed)
              types.TextMessage(
                id: '${message.id}',
                author: message.isUser ? _user : _bot,
                createdAt: message.sentAt.millisecondsSinceEpoch,
                text: message.text,
              ),
          ],
          // Not used: the input below replaces the one of the package.
          onSendPressed: (_) {},
          onMessageLongPress: _copy,
          usePreviewData: false,
          customDateHeaderText: DateFormat('dd/MM HH:mm').format,
          messageWidthRatio: 0.8,
          emojiEnlargementBehavior: EmojiEnlargementBehavior.never,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          typingIndicatorOptions: TypingIndicatorOptions(
            typingUsers: [if (state.isReplying && state.messages.last.isUser) _bot],
          ),
          l10n: const ChatL10nEn(isTyping: 'đang trả lời…'),
          theme: _theme(context),
          emptyState: _empty(context, state, cubit),
          customBottomWidget: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.error case final error?)
                MaterialBanner(
                  content: Text(error),
                  leading: const Icon(Icons.error_outline),
                  actions: [
                    TextButton(
                      onPressed: () => showChatServerSheet(context, cubit),
                      child: const Text('Máy chủ'),
                    ),
                    TextButton(onPressed: cubit.retry, child: const Text('Thử lại')),
                  ],
                ),
              if (state.isReady)
                _Composer(isReplying: state.isReplying, onSend: cubit.send, onStop: cubit.stop),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty(BuildContext context, ChatState state, ChatCubit cubit) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.forum_outlined, size: 56),
              const SizedBox(height: 16),
              Text(
                state.isReady
                    ? 'Hỏi gì đó để bắt đầu. Giữ vào tin nhắn để sao chép.'
                    : 'Cần một máy tính chạy Ollama trong cùng mạng.',
                textAlign: TextAlign.center,
              ),
              if (!state.isReady) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => showChatServerSheet(context, cubit),
                  child: const Text('Kết nối máy chủ'),
                ),
              ],
            ],
          ),
        ),
      );

  ChatTheme _theme(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.bodyLarge!;
    return DefaultChatTheme(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      primaryColor: colors.primary,
      secondaryColor: colors.surfaceContainerHighest,
      sentMessageBodyTextStyle: text.copyWith(color: colors.onPrimary),
      receivedMessageBodyTextStyle: text.copyWith(color: colors.onSurface),
      dateDividerTextStyle: Theme.of(context).textTheme.bodySmall!,
      messageInsetsHorizontal: 14,
      messageInsetsVertical: 10,
      typingIndicatorTheme: TypingIndicatorTheme(
        animatedCirclesColor: colors.onSurface,
        animatedCircleSize: 5,
        bubbleBorder: BorderRadius.circular(20),
        bubbleColor: colors.surfaceContainerHighest,
        countAvatarColor: colors.primary,
        countTextColor: colors.onPrimary,
        multipleUserTextStyle: Theme.of(context).textTheme.bodySmall!,
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer({required this.isReplying, required this.onSend, required this.onStop});

  final bool isReplying;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> with WidgetsBindingObserver {
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() => setState(() {});

  /// Room for the navigation bar, unless the keyboard covers it. Read from the view: the app lifts
  /// every page above the keyboard itself and keeps that from MediaQuery (GlobalNoKeyboardRebuild).
  double _bottomInset() {
    final view = View.of(context);
    final hidden = view.viewPadding.bottom - view.viewInsets.bottom;
    return math.max(0, hidden) / view.devicePixelRatio;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _text.dispose();
    super.dispose();
  }

  void _send() {
    if (widget.isReplying || _text.text.trim().isEmpty) return;
    widget.onSend(_text.text);
    _text.clear();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(12, 8, 8, 8 + _bottomInset()),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Nhập tin nhắn'),
              ),
            ),
            const SizedBox(width: 4),
            widget.isReplying
                ? IconButton(
                    tooltip: 'Dừng trả lời',
                    onPressed: widget.onStop,
                    icon: const Icon(Icons.stop_circle_outlined),
                  )
                : ValueListenableBuilder(
                    valueListenable: _text,
                    builder: (_, value, __) => IconButton(
                      tooltip: 'Gửi',
                      onPressed: value.text.trim().isEmpty ? null : _send,
                      icon: const Icon(Icons.send),
                    ),
                  ),
          ],
        ),
      );
}
