import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/games/turbo_lane/turbo_lane_logic.dart';
import 'package:learnflutter/features/games/turbo_lane/turbo_lane_sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TurboLaneLogic logic() => TurboLaneLogic(turboStages.first, random: Random(1));

  void run(TurboLaneLogic l, double seconds) {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      l.update(1 / 60);
    }
  }

  test('lái chuyển làn và không vượt quá 3 làn', () {
    final l = logic()..entities.clear();
    l.steer(1);
    l.steer(1);
    run(l, 0.5);
    expect(l.targetLane, 1);
    expect(l.playerX, 1);
  });

  test('đâm xe đối thủ mất 1 mạng, bất tử ngắn nên không mất tiếp ngay', () {
    final l = logic();
    l.entities
      ..clear()
      ..add(TurboEntity(EntityKind.rival, 0, 1))
      ..add(TurboEntity(EntityKind.rival, 0, 2));
    l.update(1 / 60);
    expect(l.lives, TurboLaneLogic.maxLives - 1);
    expect(l.hits, 1);
  });

  test('ăn xu cộng điểm và nạp NOS', () {
    final l = logic()..nos = 0;
    l.entities
      ..clear()
      ..add(TurboEntity(EntityKind.coin, 0, 1));
    l.update(1 / 60);
    expect(l.coins, 1);
    expect(l.nos, greaterThan(0));
  });

  test('hết mạng thì crashed, đủ quãng đường thì cleared với 3 sao nếu không va', () {
    final crash = logic()..lives = 1;
    crash.entities
      ..clear()
      ..add(TurboEntity(EntityKind.rival, 0, 1));
    crash.update(1 / 60);
    expect(crash.status, TurboStatus.crashed);

    final clear = logic()..distance = turboStages.first.targetMeters - 0.1;
    clear.entities.clear();
    clear.update(1 / 60);
    expect(clear.status, TurboStatus.cleared);
    expect(clear.stars, 3);
  });

  test('mỗi đợt sinh xe luôn chừa ít nhất một làn trống', () {
    final l = TurboLaneLogic(turboStages.last, random: Random(7));
    l.lives = 999;
    run(l, 5);
    final rivalsByZ = <int, Set<int>>{};
    for (final e in l.entities.where((e) => e.kind == EntityKind.rival)) {
      rivalsByZ.putIfAbsent(e.z.round(), () => {}).add(e.lane);
    }
    expect(rivalsByZ.values.every((lanes) => lanes.length < 3), isTrue);
  });

  test('NOS tăng tốc rồi tự tắt khi cạn', () {
    final l = logic()..nos = 0.05;
    l.entities.clear();
    final base = l.speed;
    l.setNos(true);
    expect(l.speed, greaterThan(base));
    run(l, 0.5);
    expect(l.nosOn, isFalse);
  });

  test('sự kiện: ăn xu, va xe, bật NOS, lái đều được ghi lại', () {
    final l = logic();
    l.entities
      ..clear()
      ..add(TurboEntity(EntityKind.coin, 0, 1))
      ..add(TurboEntity(EntityKind.rival, 0, 2));
    l.setNos(true);
    l.steer(-1);
    l.steer(-1); // đã ở làn trái cùng: không có sự kiện mới
    l.update(1 / 60);
    expect(l.events, containsAll([TurboEvent.nos, TurboEvent.steer, TurboEvent.coin, TurboEvent.hit]));
    expect(l.events.where((e) => e == TurboEvent.steer).length, 1);
  });

  test('tiến độ: lưu sao cao nhất, đọc lại được, dữ liệu hỏng bị kẹp về 0..3', () async {
    SharedPreferences.setMockInitialValues({
      'turbo_lane_stars': ['2', '9', 'x']
    });
    await TurboProgress.load();
    expect(TurboProgress.stars.take(3), [2, 3, 0]);
    expect(TurboProgress.unlocked(3), isFalse);

    await TurboProgress.record(2, 1);
    await TurboProgress.record(2, 0); // thấp hơn: không ghi đè
    await TurboProgress.setMuted(true);
    TurboProgress.stars.fillRange(0, TurboProgress.stars.length, 0);
    await TurboProgress.load();
    expect(TurboProgress.stars[2], 1);
    expect(TurboProgress.muted, isTrue);
  });

  test('WAV sinh ra có header RIFF hợp lệ và đúng số mẫu', () {
    final wav = synthWav([const Tone(440, 0.1)], sampleRate: 8000);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(wav.length, 44 + 800 * 2);
  });
}
