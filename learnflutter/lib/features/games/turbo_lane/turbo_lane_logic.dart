import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

/// Một chặng: quãng đường cần chạy, tốc độ nền và khoảng cách giữa các đợt xe đối thủ.
class TurboStage {
  const TurboStage(this.name, {required this.targetMeters, required this.baseSpeed, required this.spawnGap});
  final String name;
  final double targetMeters;

  /// m/s.
  final double baseSpeed;

  /// Mét giữa hai đợt sinh xe; càng nhỏ càng đông.
  final double spawnGap;
}

const turboStages = [
  TurboStage('NEON CITY', targetMeters: 1000, baseSpeed: 38, spawnGap: 52),
  TurboStage('SUNSET BAY', targetMeters: 1500, baseSpeed: 42, spawnGap: 45),
  TurboStage('CYBER TUNNEL', targetMeters: 2000, baseSpeed: 46, spawnGap: 38),
  TurboStage('DESERT RUN', targetMeters: 2500, baseSpeed: 50, spawnGap: 33),
  TurboStage('BOSS: TITAN', targetMeters: 3000, baseSpeed: 55, spawnGap: 27),
];

enum TurboStatus { running, crashed, cleared }

enum EntityKind { rival, coin }

/// Sự kiện để lớp hiển thị phát âm thanh / rung; lớp đó tự xoá sau khi xử lý.
enum TurboEvent { coin, hit, nos, steer }

class TurboEntity {
  TurboEntity(this.kind, this.lane, this.z, {this.colorIndex = 0});
  final EntityKind kind;

  /// -1, 0, 1.
  final int lane;

  /// Khoảng cách phía trước xe người chơi (m).
  double z;
  final int colorIndex;
}

/// Toàn bộ luật chơi, không phụ thuộc Flame: Flame chỉ gọi [update] và vẽ lại trạng thái.
class TurboLaneLogic {
  TurboLaneLogic(this.stage, {math.Random? random}) : _rng = random ?? math.Random();

  static const zFar = 220.0;

  /// Chiều dài xe người chơi theo trục z: vật thể có z trong [0, carLength] là đang chạm.
  static const carLength = 3.5;
  static const maxLives = 3;
  static const coinScore = 10;
  static const _steerSpeed = 7.0; // làn/giây
  static const _rivalSpeedRatio = 0.45; // xe đối thủ chạy cùng chiều, chậm hơn
  static const _nosBoost = 1.55;
  static const _nosDrain = 0.4;
  static const _coinNos = 0.12;
  static const _invulnSeconds = 1.4;

  final TurboStage stage;
  final math.Random _rng;

  final entities = <TurboEntity>[];
  final events = <TurboEvent>[];
  TurboStatus status = TurboStatus.running;
  int targetLane = 0;
  double playerX = 0; // vị trí hiển thị theo làn, trượt dần về targetLane
  double distance = 0;
  int coins = 0;
  int lives = maxLives;
  int hits = 0;
  double nos = 0.4; // 0..1
  bool nosOn = false;
  bool braking = false;
  double invuln = 0;
  double _nextSpawnAt = 60;

  double get speed => stage.baseSpeed * (nosOn ? _nosBoost : 1) * (braking ? 0.6 : 1);
  int get kmh => (speed * 3.6).round();
  int get score => distance.round() + coins * coinScore;
  double get progress => (distance / stage.targetMeters).clamp(0.0, 1.0);

  /// Sao khi qua chặng: không va = 3, va 1 lần = 2, còn lại = 1.
  int get stars => status != TurboStatus.cleared
      ? 0
      : (hits == 0
          ? 3
          : hits == 1
              ? 2
              : 1);

  void steer(int dir) {
    if (status != TurboStatus.running) return;
    final next = (targetLane + dir).clamp(-1, 1);
    if (next != targetLane) events.add(TurboEvent.steer);
    targetLane = next;
  }

  void setNos(bool on) {
    final next = on && nos > 0 && status == TurboStatus.running;
    if (next && !nosOn) events.add(TurboEvent.nos);
    nosOn = next;
  }

  void update(double dt) {
    if (status != TurboStatus.running) return;
    dt = math.min(dt, 0.05); // khung hình bị treo không làm xe "dịch chuyển tức thời"

    final dx = targetLane - playerX;
    final step = _steerSpeed * dt;
    playerX = dx.abs() <= step ? targetLane.toDouble() : playerX + step * dx.sign;

    if (nosOn) {
      nos -= _nosDrain * dt;
      if (nos <= 0) {
        nos = 0;
        nosOn = false;
      }
    }
    if (invuln > 0) invuln -= dt;

    final v = speed;
    distance += v * dt;
    for (final e in entities) {
      e.z -= e.kind == EntityKind.rival ? v * (1 - _rivalSpeedRatio) * dt : v * dt;
    }

    _collide();
    entities.removeWhere((e) => e.z < -6);

    while (distance + zFar >= _nextSpawnAt) {
      _spawnWave(_nextSpawnAt - distance);
      _nextSpawnAt += stage.spawnGap * (0.8 + _rng.nextDouble() * 0.4);
    }

    if (distance >= stage.targetMeters) status = TurboStatus.cleared;
  }

  void _collide() {
    for (final e in entities.toList()) {
      if (e.z < 0 || e.z > carLength || (e.lane - playerX).abs() > 0.6) continue;
      if (e.kind == EntityKind.coin) {
        coins++;
        events.add(TurboEvent.coin);
        nos = math.min(1, nos + _coinNos);
        entities.remove(e);
      } else if (invuln <= 0) {
        hits++;
        events.add(TurboEvent.hit);
        lives--;
        invuln = _invulnSeconds;
        entities.remove(e);
        if (lives <= 0) status = TurboStatus.crashed;
      }
    }
  }

  /// Một đợt: 1–2 xe (luôn chừa ít nhất một làn trống) và có thể kèm một hàng xu ở làn trống.
  void _spawnWave(double z) {
    final lanes = [-1, 0, 1]..shuffle(_rng);
    final rivals = stage.spawnGap < 40 && _rng.nextDouble() < 0.45 ? 2 : 1;
    for (var i = 0; i < rivals; i++) {
      entities.add(TurboEntity(EntityKind.rival, lanes[i], z, colorIndex: _rng.nextInt(3)));
    }
    if (_rng.nextDouble() < 0.7) {
      final free = lanes[rivals];
      final count = 3 + _rng.nextInt(3);
      for (var i = 0; i < count; i++) {
        entities.add(TurboEntity(EntityKind.coin, free, z + 10 + i * 7));
      }
    }
  }
}

/// Số sao từng chặng và cài đặt tắt tiếng, lưu bằng shared_preferences.
class TurboProgress {
  static const _starsKey = 'turbo_lane_stars';
  static const _mutedKey = 'turbo_lane_muted';

  static final stars = List<int>.filled(turboStages.length, 0);
  static bool muted = false;

  static bool unlocked(int i) => i == 0 || stars[i - 1] > 0;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_starsKey) ?? const [];
    for (var i = 0; i < stars.length; i++) {
      // Dữ liệu lưu có thể cũ/hỏng (đổi số chặng, sửa tay): giữ trong 0..3.
      stars[i] = i < saved.length ? (int.tryParse(saved[i]) ?? 0).clamp(0, 3) : 0;
    }
    muted = prefs.getBool(_mutedKey) ?? false;
  }

  /// Chỉ lưu khi đạt nhiều sao hơn trước.
  static Future<void> record(int i, int s) async {
    if (s <= stars[i]) return;
    stars[i] = s;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_starsKey, [for (final v in stars) '$v']);
  }

  static Future<void> setMuted(bool value) async {
    muted = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_mutedKey, value);
  }
}
