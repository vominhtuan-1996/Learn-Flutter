import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Note extends Equatable {
  const Note({required this.id, required this.text, this.isSynced = false});

  Note.fromJson(Map<String, dynamic> json)
      : this(id: json['id'], text: json['text'], isSynced: json['isSynced']);

  /// Made on the device. The server tells by it that a note sent twice is the same one.
  final String id;
  final String text;
  final bool isSynced;

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'isSynced': isSynced};

  @override
  List<Object?> get props => [id, text, isSynced];
}

class OfflineNotesState extends Equatable {
  const OfflineNotesState({this.notes = const [], this.isOnline = false, this.isSyncing = false});

  final List<Note> notes;
  final bool isOnline;
  final bool isSyncing;

  int get waiting => notes.where((note) => !note.isSynced).length;

  OfflineNotesState copyWith({List<Note>? notes, bool? isOnline, bool? isSyncing}) =>
      OfflineNotesState(
        notes: notes ?? this.notes,
        isOnline: isOnline ?? this.isOnline,
        isSyncing: isSyncing ?? this.isSyncing,
      );

  @override
  List<Object?> get props => [notes, isOnline, isSyncing];
}

/// Notes are saved on the device first and sent when there is a network.
class OfflineNotesCubit extends Cubit<OfflineNotesState> {
  OfflineNotesCubit({
    required this.prefs,
    required Stream<bool> online,
    required this.send,
  }) : super(OfflineNotesState(notes: _load(prefs))) {
    _online = online.listen((isOnline) {
      emit(state.copyWith(isOnline: isOnline));
      sync();
    });
  }

  static const _key = 'offline_notes';

  final SharedPreferences prefs;

  /// Hands one note to the server. Throws if that fails.
  final Future<void> Function(Note note) send;
  late final StreamSubscription<bool> _online;

  static List<Note> _load(SharedPreferences prefs) => [
        for (final json in prefs.getStringList(_key) ?? const <String>[])
          Note.fromJson(jsonDecode(json) as Map<String, dynamic>),
      ];

  Future<void> _put(List<Note> notes) async {
    emit(state.copyWith(notes: notes));
    await prefs.setStringList(_key, [for (final note in notes) jsonEncode(note.toJson())]);
  }

  Future<void> add(String text) async {
    if (text.trim().isEmpty) return;
    final id = '${DateTime.now().microsecondsSinceEpoch}';
    await _put([...state.notes, Note(id: id, text: text.trim())]);
    await sync();
  }

  Future<void> clear() => _put(const []);

  /// Sends what is waiting, oldest first. Stops at the first failure and keeps the rest.
  Future<void> sync() async {
    if (state.isSyncing || !state.isOnline) return;
    emit(state.copyWith(isSyncing: true));
    try {
      // Looks again each time: notes can come in, or go, while one is on its way.
      while (!isClosed && state.isOnline) {
        final next = state.notes.where((note) => !note.isSynced).firstOrNull;
        if (next == null) break;
        await send(next);
        if (isClosed) return;
        await _put([
          for (final note in state.notes)
            note.id == next.id ? Note(id: note.id, text: note.text, isSynced: true) : note,
        ]);
      }
    } catch (_) {
      // Still waiting; the next change of the network or the button tries again.
    }
    if (!isClosed) emit(state.copyWith(isSyncing: false));
  }

  @override
  Future<void> close() async {
    await _online.cancel();
    return super.close();
  }
}
