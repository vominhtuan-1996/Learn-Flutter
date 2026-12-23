import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/chat/chat_cubit.dart';
import 'package:learnflutter/features/chat/ollama_client.dart';

/// Asks for the address of the server, then for one of its models.
Future<void> showChatServerSheet(BuildContext context, ChatCubit cubit) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ChatServerSheet(cubit),
    );

class _ChatServerSheet extends StatefulWidget {
  const _ChatServerSheet(this.cubit);

  final ChatCubit cubit;

  @override
  State<_ChatServerSheet> createState() => _ChatServerSheetState();
}

class _ChatServerSheetState extends State<_ChatServerSheet> {
  late final _address = TextEditingController(text: widget.cubit.state.server?.toString());
  Uri? _server;
  List<String>? _models;
  String? _error;
  bool _isLoading = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    if (_isLoading) return;
    final server = OllamaClient.parseServer(_address.text);
    setState(() {
      _models = null;
      _server = server;
      _error = server == null ? 'Địa chỉ không đúng, ví dụ 192.168.1.5:11434' : null;
      _isLoading = server != null;
    });
    if (server == null) return;
    try {
      final models = await widget.cubit.client.models(server);
      if (!mounted) return;
      setState(() {
        _models = models;
        if (models.isEmpty) _error = 'Máy chủ chưa có model. Chạy: ollama pull llama3.2';
      });
    } on ChatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _choose(String model) {
    widget.cubit.connect(_server!, model);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20,
            24,
            20,
            24 +
                math.max(MediaQuery.viewInsetsOf(context).bottom,
                    MediaQuery.viewPaddingOf(context).bottom)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Máy chủ AI', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              controller: _address,
              keyboardType: TextInputType.url,
              autocorrect: false,
              onSubmitted: (_) => _find(),
              decoration: InputDecoration(
                labelText: 'Địa chỉ Ollama',
                hintText: '192.168.1.5:11434',
                helperText: 'Trên máy tính, chạy: OLLAMA_HOST=0.0.0.0 ollama serve',
                helperMaxLines: 2,
                errorText: _error,
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _isLoading ? null : _find,
              child: Text(_isLoading ? 'Đang tìm…' : 'Tìm model'),
            ),
            for (final model in _models ?? const <String>[])
              ListTile(
                title: Text(model),
                trailing: model == widget.cubit.state.model ? const Icon(Icons.check) : null,
                onTap: () => _choose(model),
              ),
          ],
        ),
      );
}
