import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

enum TurboSfx { coin, hit, nos, steer, clear, crash }

enum Wave { square, triangle, noise }

/// Một nốt: tần số trượt từ [freq] tới [slideTo] trong [seconds].
class Tone {
  const Tone(this.freq, this.seconds, {this.wave = Wave.square, this.volume = 0.5, double? slideTo})
      : slideTo = slideTo ?? freq;
  final double freq;
  final double slideTo;
  final double seconds;
  final Wave wave;
  final double volume;
}

/// Sinh WAV PCM 16-bit mono từ chuỗi nốt (tiếng 8-bit kiểu máy game cũ), không cần file asset.
Uint8List synthWav(List<Tone> tones, {int sampleRate = 22050}) {
  final rng = math.Random(3);
  final samples = <int>[];
  for (final t in tones) {
    final n = (t.seconds * sampleRate).round();
    var phase = 0.0;
    var noise = 0.0;
    for (var i = 0; i < n; i++) {
      final p = i / n;
      final f = t.freq + (t.slideTo - t.freq) * p;
      phase = (phase + f / sampleRate) % 1;
      final v = switch (t.wave) {
        Wave.square => phase < 0.5 ? 1.0 : -1.0,
        Wave.triangle => 1 - 4 * (phase - 0.5).abs(),
        // Nhiễu giữ giá trị theo tần số => tiếng "rè" có cao độ.
        Wave.noise => (i % math.max(1, (sampleRate / f).round()) == 0) ? (noise = rng.nextDouble() * 2 - 1) : noise,
      };
      // Bao biên: vào nhanh, ra nhanh để không có tiếng "tách".
      final env = math.min(1.0, math.min(i / 60, (n - i) / 200));
      samples.add((v * t.volume * env * 32767).round().clamp(-32768, 32767));
    }
  }
  final data = ByteData(44 + samples.length * 2);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

double _note(int semitonesFromA4) => 440 * math.pow(2, semitonesFromA4 / 12).toDouble();

final Map<TurboSfx, List<Tone>> _sfx = {
  TurboSfx.coin: [Tone(_note(14), 0.05, volume: 0.35), Tone(_note(19), 0.12, volume: 0.35)],
  TurboSfx.steer: [const Tone(300, 0.04, wave: Wave.triangle, volume: 0.4, slideTo: 420)],
  TurboSfx.nos: [const Tone(180, 0.45, wave: Wave.noise, volume: 0.35, slideTo: 1400)],
  TurboSfx.hit: [const Tone(900, 0.3, wave: Wave.noise, volume: 0.55, slideTo: 80)],
  TurboSfx.crash: [
    const Tone(700, 0.5, wave: Wave.noise, volume: 0.6, slideTo: 40),
    Tone(_note(-9), 0.15, volume: 0.35),
    Tone(_note(-14), 0.4, volume: 0.35),
  ],
  TurboSfx.clear: [
    for (final s in [3, 7, 10, 15]) Tone(_note(s), 0.11, volume: 0.35),
    Tone(_note(15), 0.35, volume: 0.35),
  ],
};

/// Nhạc nền 4 ô nhịp lặp lại: bass tam giác + hợp âm rải sóng vuông nhỏ tiếng.
List<Tone> _musicTones() {
  const bass = [-21, -21, -16, -16, -19, -19, -14, -12]; // A2 A2 D3 D3 B2 B2 E3 F#3
  const arp = [
    [0, 3, 7, 12],
    [5, 8, 12, 17],
    [2, 5, 9, 14],
    [7, 11, 14, 19],
  ];
  final out = <Tone>[];
  for (var bar = 0; bar < 4; bar++) {
    for (var step = 0; step < 8; step++) {
      out
        ..add(Tone(_note(bass[(bar * 2 + step ~/ 4) % bass.length]), 0.09, wave: Wave.triangle, volume: 0.5))
        ..add(Tone(_note(arp[bar][step % 4]), 0.09, volume: 0.12));
    }
  }
  return out;
}

/// Phát hiệu ứng và nhạc nền. Lỗi âm thanh không được làm hỏng game: nuốt lỗi, chỉ log ở debug.
class TurboSound {
  TurboSound._();
  static final instance = TurboSound._();

  final _players = <TurboSfx, AudioPlayer>{};
  final _files = <TurboSfx, String>{};
  AudioPlayer? _music;
  String? _musicFile;
  Future<void>? _ready;
  bool muted = false;

  Future<void> init() => _ready ??= _build();

  Future<void> _build() async {
    try {
      final dir = await getTemporaryDirectory();
      Future<String> write(String name, List<Tone> tones) async {
        final f = File('${dir.path}/turbo_$name.wav');
        if (!f.existsSync()) await f.writeAsBytes(synthWav(tones));
        return f.path;
      }

      for (final e in _sfx.entries) {
        _files[e.key] = await write(e.key.name, e.value);
        _players[e.key] = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
      }
      _musicFile = await write('music_v1', _musicTones());
      _music = AudioPlayer()..setReleaseMode(ReleaseMode.loop);
    } catch (e) {
      debugPrint('TurboSound init failed: $e');
    }
  }

  Future<void> play(TurboSfx sfx) async {
    if (muted) return;
    final player = _players[sfx], file = _files[sfx];
    if (player == null || file == null) return;
    try {
      await player.stop();
      await player.play(DeviceFileSource(file), volume: 0.8);
    } catch (e) {
      debugPrint('TurboSound play failed: $e');
    }
  }

  Future<void> startMusic() async {
    final file = _musicFile;
    if (muted || file == null) return;
    try {
      await _music?.play(DeviceFileSource(file), volume: 0.35);
    } catch (e) {
      debugPrint('TurboSound music failed: $e');
    }
  }

  Future<void> pauseMusic() async => _music?.pause();
  Future<void> resumeMusic() async {
    if (!muted) await _music?.resume();
  }

  Future<void> stopMusic() async => _music?.stop();

  void setMuted(bool value) {
    muted = value;
    if (value) stopMusic();
  }
}
