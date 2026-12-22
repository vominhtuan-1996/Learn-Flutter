import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;

import 'turbo_lane_logic.dart';
import 'turbo_lane_sound.dart';

/// Vẽ đường 3D giả (chiếu phối cảnh) bằng Canvas; luật chơi nằm ở [TurboLaneLogic].
class TurboLaneGame extends FlameGame with KeyboardEvents, HorizontalDragDetector {
  TurboLaneGame(this.stageIndex) : logic = TurboLaneLogic(turboStages[stageIndex]);

  static const hudOverlay = 'hud';
  static const pauseOverlay = 'pause';
  static const endOverlay = 'end';

  final int stageIndex;
  TurboLaneLogic logic;

  /// Tăng mỗi khung hình để HUD (widget Flutter) vẽ lại.
  final tick = ValueNotifier<int>(0);

  static const _pink = Color(0xFFFF2E88);
  static const _cyan = Color(0xFF22D3EE);
  static const _yellow = Color(0xFFFACC15);
  static const _rivalColors = [Color(0xFFF97316), Color(0xFF8B5CF6), Color(0xFF22C55E)];
  static const _zNear = 9.0;
  static const _laneDash = 14.0;

  @override
  Color backgroundColor() => const Color(0xFF0D0820);

  @override
  Future<void> onLoad() async {
    overlays.add(hudOverlay);
    await _sound.init();
    _sound.startMusic();
  }

  @override
  void onRemove() {
    _sound.stopMusic();
    super.onRemove();
  }

  final _sound = TurboSound.instance;

  void setMuted(bool value) {
    _sound.setMuted(value);
    TurboProgress.setMuted(value);
    if (!value && !paused && logic.status == TurboStatus.running) _sound.startMusic();
  }

  void restart() {
    logic = TurboLaneLogic(turboStages[stageIndex]);
    overlays
      ..remove(endOverlay)
      ..remove(pauseOverlay);
    resumeEngine();
    _sound.startMusic();
  }

  void togglePause() {
    if (logic.status != TurboStatus.running) return;
    if (paused) {
      overlays.remove(pauseOverlay);
      resumeEngine();
      _sound.resumeMusic();
    } else {
      overlays.add(pauseOverlay);
      pauseEngine();
      _sound.pauseMusic();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final before = logic.status;
    logic.update(dt);
    tick.value++;
    for (final e in logic.events) {
      _sound.play(switch (e) {
        TurboEvent.coin => TurboSfx.coin,
        TurboEvent.hit => TurboSfx.hit,
        TurboEvent.nos => TurboSfx.nos,
        TurboEvent.steer => TurboSfx.steer,
      });
      if (e == TurboEvent.hit) HapticFeedback.mediumImpact();
    }
    logic.events.clear();
    if (before == TurboStatus.running && logic.status != TurboStatus.running) {
      final cleared = logic.status == TurboStatus.cleared;
      if (cleared) TurboProgress.record(stageIndex, logic.stars);
      _sound.stopMusic();
      _sound.play(cleared ? TurboSfx.clear : TurboSfx.crash);
      HapticFeedback.heavyImpact();
      overlays.add(endOverlay);
    }
  }

  // --- Điều khiển: vuốt ngang, phím mũi tên / A D, Space = NOS ---

  double _dragDx = 0;

  @override
  void onHorizontalDragStart(DragStartInfo info) => _dragDx = 0;

  @override
  void onHorizontalDragUpdate(DragUpdateInfo info) {
    _dragDx += info.delta.global.x;
    if (_dragDx.abs() > 40) {
      logic.steer(_dragDx.sign.toInt());
      _dragDx = 0;
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowLeft || event.logicalKey == LogicalKeyboardKey.keyA) {
        logic.steer(-1);
      } else if (event.logicalKey == LogicalKeyboardKey.arrowRight || event.logicalKey == LogicalKeyboardKey.keyD) {
        logic.steer(1);
      } else if (event.logicalKey == LogicalKeyboardKey.escape) {
        togglePause();
      }
    }
    logic.setNos(keysPressed.contains(LogicalKeyboardKey.space));
    logic.braking = keysPressed.contains(LogicalKeyboardKey.arrowDown) || keysPressed.contains(LogicalKeyboardKey.keyS);
    return KeyEventResult.handled;
  }

  // --- Chiếu phối cảnh ---

  double get _horizon => size.y * 0.385;
  double get _bottom => size.y * 1.02;

  /// 1 ở z = 0 (sát camera), nhỏ dần về 0 ở chân trời.
  double _scale(double z) => _zNear / (z + _zNear);
  double _y(double z) => _horizon + (_bottom - _horizon) * _scale(z);
  double get _laneW => size.x * 0.2; // bề rộng một làn ở z = 0
  double _x(double lane, double z) => size.x / 2 + lane * _laneW * _scale(z);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _drawSky(canvas);
    _drawGround(canvas);
    _drawRoad(canvas);
    // Vẽ xa trước, gần sau.
    final sorted = [...logic.entities]..sort((a, b) => b.z.compareTo(a.z));
    for (final e in sorted) {
      if (e.z > TurboLaneLogic.zFar || e.z < -4) continue;
      e.kind == EntityKind.coin ? _drawCoin(canvas, e) : _drawRival(canvas, e);
    }
    _drawPlayer(canvas);
    if (logic.nosOn) _drawSpeedLines(canvas);
  }

  void _drawSky(Canvas c) {
    final h = _horizon;
    c.drawRect(
      Rect.fromLTWH(0, 0, size.x, h),
      Paint()..shader = Gradient.linear(Offset.zero, Offset(0, h), const [Color(0xFF0A0820), Color(0xFF8C1A73)]),
    );
    final r = h * 0.48;
    final sun = Offset(size.x / 2, h - r * 0.28);
    c.drawCircle(
        sun,
        r * 1.15,
        Paint()
          ..color = _pink.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30));
    c.save();
    c.clipRect(Rect.fromLTWH(0, 0, size.x, h));
    c.drawCircle(
      sun,
      r,
      Paint()..shader = Gradient.linear(sun.translate(0, -r), sun.translate(0, r), const [Color(0xFFFFD933), _pink]),
    );
    // Sọc ngang cắt qua nửa dưới mặt trời.
    final stripe = Paint()..color = const Color(0xFF7A1868);
    for (var i = 0; i < 4; i++) {
      final y = sun.dy + r * (0.1 + i * 0.17);
      c.drawRect(Rect.fromLTWH(sun.dx - r, y, r * 2, 2.0 + i * 1.5), stripe);
    }
    c.restore();
    final m = Path()..moveTo(0, h);
    const peaks = [0.0, 0.07, 0.14, 0.22, 0.3, 0.36, 0.44, 0.56, 0.64, 0.72, 0.8, 0.88, 0.95, 1.0];
    for (var i = 0; i < peaks.length; i++) {
      m.lineTo(size.x * peaks[i], h - (i.isOdd ? h * 0.22 : h * 0.08) - (i % 3) * h * 0.04);
    }
    m
      ..lineTo(size.x, h)
      ..close();
    c.drawPath(m, Paint()..color = const Color(0xFF1F0D40));
    c.drawPath(
        m,
        Paint()
          ..color = _cyan.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
  }

  void _drawGround(Canvas c) {
    c.drawRect(Rect.fromLTRB(0, _horizon, size.x, size.y), Paint()..color = const Color(0xFF0D0820));
    final grid = Paint()
      ..color = const Color(0xFF8B5CF6).withValues(alpha: 0.35)
      ..strokeWidth = 1;
    const step = 20.0;
    final offset = logic.distance % step;
    for (var z = step - offset; z < TurboLaneLogic.zFar; z += step) {
      final y = _y(z);
      c.drawLine(Offset(0, y), Offset(size.x, y), grid);
    }
    for (var lane = -9; lane <= 9; lane += 2) {
      c.drawLine(Offset(_x(lane * 1.0, TurboLaneLogic.zFar * 4), _horizon), Offset(_x(lane * 1.0, -2), _bottom), grid);
    }
  }

  void _drawRoad(Canvas c) {
    const zTop = TurboLaneLogic.zFar * 4;
    final road = Path()
      ..moveTo(_x(-1.5, zTop), _horizon)
      ..lineTo(_x(1.5, zTop), _horizon)
      ..lineTo(_x(1.5, -2), _bottom)
      ..lineTo(_x(-1.5, -2), _bottom)
      ..close();
    c.drawPath(
      road,
      Paint()
        ..shader = Gradient.linear(Offset(0, _horizon), Offset(0, size.y),
            const [Color(0xFF4D1F61), Color(0xFF211F33), Color(0xFF1A1C2B)], [0, 0.35, 1]),
    );
    for (final (side, color) in [(-1.5, _pink), (1.5, _cyan)]) {
      final a = Offset(_x(side, zTop), _horizon);
      final b = Offset(_x(side, -2), _bottom);
      c.drawLine(
          a,
          b,
          Paint()
            ..color = color.withValues(alpha: 0.6)
            ..strokeWidth = 8
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      c.drawLine(
          a,
          b,
          Paint()
            ..color = color
            ..strokeWidth = 3);
    }
    final dash = Paint()..color = const Color(0xB3FFFFFF);
    final offset = logic.distance % _laneDash;
    for (var z = _laneDash - offset - _laneDash; z < TurboLaneLogic.zFar; z += _laneDash) {
      final z1 = z + _laneDash * 0.45;
      for (final lane in [-0.5, 0.5]) {
        final w0 = 3 * _scale(z), w1 = 3 * _scale(z1);
        c.drawPath(
          Path()
            ..moveTo(_x(lane, z) - w0, _y(z))
            ..lineTo(_x(lane, z) + w0, _y(z))
            ..lineTo(_x(lane, z1) + w1, _y(z1))
            ..lineTo(_x(lane, z1) - w1, _y(z1))
            ..close(),
          dash,
        );
      }
    }
  }

  void _drawCoin(Canvas c, TurboEntity e) {
    final s = _scale(e.z);
    final r = _laneW * 0.12 * s;
    final center = Offset(_x(e.lane.toDouble(), e.z), _y(e.z) - r * 1.6);
    c.drawCircle(
        center,
        r * 1.8,
        Paint()
          ..color = _yellow.withValues(alpha: 0.25)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r));
    c.drawCircle(center, r, Paint()..color = _yellow);
    c.drawCircle(
        center,
        r,
        Paint()
          ..color = const Color(0xFFFFEE99)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, r * 0.25));
  }

  void _drawRival(Canvas c, TurboEntity e) {
    final s = _scale(e.z);
    _drawCar(c, Offset(_x(e.lane.toDouble(), e.z), _y(e.z)), _laneW * 0.62 * s, _rivalColors[e.colorIndex]);
  }

  void _drawPlayer(Canvas c) {
    // Chạm xe: nhấp nháy trong thời gian bất tử.
    if (logic.invuln > 0 && (logic.invuln * 10).floor().isEven) return;
    final base = Offset(_x(logic.playerX, 0), size.y * 0.97);
    final tilt = (logic.targetLane - logic.playerX) * 0.12;
    c.save();
    c.translate(base.dx, base.dy);
    c.rotate(tilt);
    _drawCar(c, Offset.zero, _laneW * 0.66, _pink, glow: true);
    if (logic.nosOn) {
      final w = _laneW * 0.66;
      final flame = Paint()
        ..color = _cyan
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      for (final dx in [-0.25, 0.25]) {
        c.drawOval(Rect.fromCenter(center: Offset(w * dx, 4), width: w * 0.12, height: w * 0.2), flame);
      }
    }
    c.restore();
  }

  /// Xe nhìn từ phía sau; [bottom] là điểm giữa mép dưới, [w] là bề ngang.
  void _drawCar(Canvas c, Offset bottom, double w, Color color, {bool glow = false}) {
    final h = w * 0.73;
    final l = bottom.dx - w / 2, t = bottom.dy - h;
    Rect r(double x, double y, double rw, double rh) => Rect.fromLTWH(l + x * w, t + y * h, rw * w, rh * h);

    c.drawOval(Rect.fromCenter(center: bottom.translate(0, -h * 0.02), width: w * 1.1, height: h * 0.22),
        Paint()..color = const Color(0x8C000000));
    final dark = Paint()..color = const Color(0xFF0A0A0D);
    c.drawRRect(RRect.fromRectAndRadius(r(0.03, 0.64, 0.17, 0.33), Radius.circular(w * 0.04)), dark);
    c.drawRRect(RRect.fromRectAndRadius(r(0.8, 0.64, 0.17, 0.33), Radius.circular(w * 0.04)), dark);
    final cabin = Path()
      ..moveTo(l + 0.17 * w, t + 0.4 * h)
      ..lineTo(l + 0.3 * w, t)
      ..lineTo(l + 0.7 * w, t)
      ..lineTo(l + 0.83 * w, t + 0.4 * h)
      ..close();
    c.drawPath(cabin, Paint()..color = Color.lerp(color, const Color(0xFF000000), 0.25)!);
    final glass = Path()
      ..moveTo(l + 0.27 * w, t + 0.35 * h)
      ..lineTo(l + 0.35 * w, t + 0.08 * h)
      ..lineTo(l + 0.65 * w, t + 0.08 * h)
      ..lineTo(l + 0.73 * w, t + 0.35 * h)
      ..close();
    c.drawPath(
        glass,
        Paint()
          ..shader =
              Gradient.linear(Offset(0, t), Offset(0, t + 0.35 * h), const [Color(0xFF335A8C), Color(0xFF0F172A)]));
    c.drawRRect(RRect.fromRectAndRadius(r(0, 0.36, 1, 0.53), Radius.circular(w * 0.1)), Paint()..color = color);
    final tail = Paint()..color = const Color(0xFFFF4D66);
    for (final x in [0.05, 0.68]) {
      final rect = r(x, 0.47, 0.27, 0.09);
      if (glow) {
        c.drawRRect(
            RRect.fromRectAndRadius(rect.inflate(w * 0.03), Radius.circular(w * 0.05)),
            Paint()
              ..color = const Color(0x99FF334D)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.06));
      }
      c.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(w * 0.03)), tail);
    }
    c.drawRect(r(0.39, 0.64, 0.22, 0.11), Paint()..color = const Color(0xE6FFFFFF));
    c.drawRRect(RRect.fromRectAndRadius(r(0.13, 0.8, 0.74, 0.07), Radius.circular(w * 0.02)),
        Paint()..color = const Color(0xFF1A0D1A));
  }

  void _drawSpeedLines(Canvas c) {
    final p = Paint()
      ..color = const Color(0x59FFFFFF)
      ..strokeWidth = 2;
    final phase = (logic.distance * 0.08) % 1;
    for (var i = 0; i < 8; i++) {
      final side = i.isEven ? -1 : 1;
      final f = ((i / 8) + phase) % 1;
      final from =
          Offset(size.x / 2 + side * size.x * (0.2 + f * 0.3), _horizon + (size.y - _horizon) * (0.3 + f * 0.6));
      c.drawLine(from, from.translate(side * size.x * 0.06, size.y * 0.12), p);
    }
  }
}
