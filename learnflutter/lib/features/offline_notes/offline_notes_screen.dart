import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:learnflutter/features/offline_notes/offline_notes_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Turn on airplane mode, write notes, turn it off: they are sent by themselves.
class OfflineNotesScreen extends StatefulWidget {
  const OfflineNotesScreen({super.key});

  @override
  State<OfflineNotesScreen> createState() => _OfflineNotesScreenState();
}

class _OfflineNotesScreenState extends State<OfflineNotesScreen> {
  final _prefs = SharedPreferences.getInstance();
  final _text = TextEditingController();

  /// Being connected to a network is not proof that the server can be reached; a failed send
  /// covers that case.
  static Stream<bool> _online() async* {
    bool isOnline(List<ConnectivityResult> now) => now.any((r) => r != ConnectivityResult.none);
    final connectivity = Connectivity();
    yield isOnline(await connectivity.checkConnectivity());
    yield* connectivity.onConnectivityChanged.map(isOnline);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Ghi chú offline')),
        body: FutureBuilder(
          future: _prefs,
          builder: (_, snapshot) {
            final prefs = snapshot.data;
            if (prefs == null) return const Center(child: CircularProgressIndicator());
            return BlocProvider(
              create: (_) => OfflineNotesCubit(
                prefs: prefs,
                online: _online(),
                // ponytail: made-up server, a real one goes through ApiClient.
                send: (_) => Future.delayed(const Duration(milliseconds: 900)),
              ),
              child: BlocBuilder<OfflineNotesCubit, OfflineNotesState>(builder: _body),
            );
          },
        ),
      );

  Widget _body(BuildContext context, OfflineNotesState state) {
    final cubit = context.read<OfflineNotesCubit>();
    void add() {
      cubit.add(_text.text);
      _text.clear();
    }

    return Column(
      children: [
        ListTile(
          leading: Icon(state.isOnline ? Icons.cloud_done : Icons.cloud_off),
          title: Text(state.isOnline ? 'Có mạng' : 'Mất mạng'),
          subtitle: Text(state.isSyncing ? 'Đang gửi…' : '${state.waiting} ghi chú chờ gửi'),
          trailing: IconButton(
            tooltip: 'Xoá hết',
            onPressed: cubit.clear,
            icon: const Icon(Icons.delete_outline),
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final note in state.notes.reversed)
                ListTile(
                  title: Text(note.text),
                  trailing: Icon(
                    note.isSynced ? Icons.check : Icons.schedule,
                    semanticLabel: note.isSynced ? 'Đã gửi' : 'Chờ gửi',
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    onSubmitted: (_) => add(),
                    decoration: const InputDecoration(hintText: 'Viết ghi chú'),
                  ),
                ),
                IconButton(tooltip: 'Thêm', onPressed: add, icon: const Icon(Icons.send)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
