import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum PiStatus { idle, running, paused, failed }

class PiState extends Equatable {
  const PiState({this.status = PiStatus.idle, this.samples = 0, this.inside = 0, this.error});

  final PiStatus status;
  final int samples;
  final int inside;
  final String? error;

  double? get pi => samples == 0 ? null : 4 * inside / samples;

  PiState copyWith({PiStatus? status, int? samples, int? inside, String? error}) => PiState(
        status: status ?? this.status,
        samples: samples ?? this.samples,
        inside: inside ?? this.inside,
        error: error,
      );

  @override
  List<Object?> get props => [status, samples, inside, error];
}

enum _Command { pause, resume, fail }

/// An isolate that lives until it is told to stop, with messages both ways: commands go in,
/// results come out.
class PiWorkerCubit extends Cubit<PiState> {
  PiWorkerCubit() : super(const PiState());

  Isolate? _isolate;
  ReceivePort? _port;
  SendPort? _commands;

  Future<void> start() async {
    if (_port != null) return;
    final port = _port = ReceivePort();
    emit(const PiState(status: PiStatus.running));
    port.listen((message) => _onMessage(port, message));
    final isolate = await Isolate.spawn(
      _main,
      port.sendPort,
      onError: port.sendPort,
      debugName: 'pi worker',
    );
    // Stopped, or the page closed, before the isolate was there.
    if (_port != port) return isolate.kill(priority: Isolate.immediate);
    _isolate = isolate;
  }

  void _onMessage(ReceivePort port, Object? message) {
    if (_port != port) return;
    switch (message) {
      case SendPort():
        _commands = message;
        if (state.status == PiStatus.paused) message.send(_Command.pause);
      case (final int samples, final int inside):
        emit(state.copyWith(samples: samples, inside: inside));
      case [final Object? error, _]: // From onError: the message and the stack trace, as text.
        _close();
        emit(state.copyWith(status: PiStatus.failed, error: '$error'));
    }
  }

  void pause() {
    if (state.status != PiStatus.running) return;
    _commands?.send(_Command.pause);
    emit(state.copyWith(status: PiStatus.paused));
  }

  void resume() {
    if (state.status != PiStatus.paused) return;
    _commands?.send(_Command.resume);
    emit(state.copyWith(status: PiStatus.running));
  }

  /// Makes the isolate throw. The app goes on: isolates share nothing.
  void fail() => _commands?.send(_Command.fail);

  void stop() {
    _close();
    emit(const PiState());
  }

  void _close() {
    _isolate?.kill(priority: Isolate.immediate);
    _port?.close();
    _isolate = null;
    _port = null;
    _commands = null;
  }

  @override
  Future<void> close() {
    _close();
    return super.close();
  }

  /// Runs in the isolate: throws darts at a square and counts those inside the circle.
  static Future<void> _main(SendPort results) async {
    final commands = ReceivePort();
    results.send(commands.sendPort);
    Completer<void>? pause;
    commands.listen((command) {
      switch (command as _Command) {
        case _Command.pause:
          pause ??= Completer();
        case _Command.resume:
          pause?.complete();
          pause = null;
        case _Command.fail:
          throw StateError('Lỗi thử trong isolate');
      }
    });

    final random = Random();
    var samples = 0;
    var inside = 0;
    while (true) {
      await pause?.future;
      // Ten results a second: more would only keep the UI busy.
      final watch = Stopwatch()..start();
      while (watch.elapsedMilliseconds < 100) {
        for (var i = 0; i < 10000; i++) {
          final x = random.nextDouble();
          final y = random.nextDouble();
          if (x * x + y * y <= 1) inside++;
        }
        samples += 10000;
      }
      results.send((samples, inside));
      await Future<void>.delayed(Duration.zero); // Commands only get in between two turns.
    }
  }
}
