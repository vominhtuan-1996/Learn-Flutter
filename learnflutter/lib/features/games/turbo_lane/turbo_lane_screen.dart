import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'turbo_lane_game.dart';
import 'turbo_lane_logic.dart';
import 'turbo_lane_sound.dart';

const _bg = Color(0xFF120A29);
const _panel = Color(0xFF1A0D33);
const _ink = Color(0xFF0D0519);
const _pink = Color(0xFFFF2E88);
const _cyan = Color(0xFF22D3EE);
const _yellow = Color(0xFFFACC15);
const _green = Color(0xFF22C55E);
const _locked = Color(0xFF403359);

TextStyle _pixel(double size, [Color color = Colors.white]) =>
    GoogleFonts.pressStart2p(fontSize: size, color: color, height: 1.2);

/// Game đua xe Turbo Lane (Flame): chọn chặng kiểu stepper retro rồi vào màn chơi quay ngang.
class TurboLaneScreen extends StatefulWidget {
  const TurboLaneScreen({super.key});

  @override
  State<TurboLaneScreen> createState() => _TurboLaneScreenState();
}

class _TurboLaneScreenState extends State<TurboLaneScreen> {
  TurboLaneGame? _game;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    TurboProgress.load().then((_) {
      TurboSound.instance.muted = TurboProgress.muted;
      if (mounted) setState(() => _loaded = true);
    });
  }

  bool _loaded = false;

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _play(int stage) => setState(() => _game = TurboLaneGame(stage));
  void _menu() => setState(() => _game = null);

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (!_loaded)
            const SizedBox()
          else if (game == null)
            _StageSelect(onStart: _play, onBack: () => Navigator.of(context).maybePop())
          else
            GameWidget<TurboLaneGame>(
              key: ObjectKey(game),
              game: game,
              autofocus: true,
              overlayBuilderMap: {
                TurboLaneGame.hudOverlay: (_, g) => _Hud(game: g),
                TurboLaneGame.pauseOverlay: (_, g) => _PauseMenu(game: g, onQuit: _menu),
                TurboLaneGame.endOverlay: (_, g) => _EndMenu(
                      game: g,
                      onMenu: _menu,
                      onNext: g.stageIndex + 1 < turboStages.length ? () => _play(g.stageIndex + 1) : null,
                    ),
              },
            ),
          const IgnorePointer(child: CustomPaint(painter: _Scanlines())),
        ],
      ),
    );
  }
}

// ---------------- Chọn chặng ----------------

class _StageSelect extends StatefulWidget {
  const _StageSelect({required this.onStart, required this.onBack});
  final ValueChanged<int> onStart;
  final VoidCallback onBack;

  @override
  State<_StageSelect> createState() => _StageSelectState();
}

class _StageSelectState extends State<_StageSelect> {
  // Mặc định chọn chặng mở khoá xa nhất.
  late int _selected = List.generate(turboStages.length, (i) => i).lastWhere(TurboProgress.unlocked);

  @override
  Widget build(BuildContext context) {
    final totalStars = TurboProgress.stars.fold(0, (a, b) => a + b);
    final stage = turboStages[_selected];
    return Container(
      decoration: const BoxDecoration(
        gradient:
            LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_bg, Color(0xFF330D45)]),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              Row(
                children: [
                  _PixelButton(label: '<', onTap: widget.onBack, width: 44, height: 40),
                  Expanded(
                    child: Column(children: [
                      Text('SELECT STAGE',
                          style: _pixel(20, _yellow)
                              .copyWith(shadows: const [Shadow(color: _pink, offset: Offset(3, 3))])),
                      const SizedBox(height: 10),
                      Text('WORLD 1 - RETRO HIGHWAY', style: _pixel(8, _cyan)),
                    ]),
                  ),
                  _PixelButton(
                    label: TurboProgress.muted ? 'SND OFF' : 'SND ON',
                    size: 7,
                    width: 84,
                    height: 40,
                    onTap: () => setState(() {
                      TurboProgress.setMuted(!TurboProgress.muted);
                      TurboSound.instance.setMuted(TurboProgress.muted);
                    }),
                  ),
                  const SizedBox(width: 12),
                  _PixelBox(
                    border: _yellow,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Text('★ $totalStars/${turboStages.length * 3}',
                        style: const TextStyle(color: _yellow, fontWeight: FontWeight.w900, fontSize: 15)),
                  ),
                ],
              ),
              Expanded(child: LayoutBuilder(builder: (context, c) => _track(c.biggest))),
              _PixelBox(
                border: _cyan,
                shadow: _cyan.withValues(alpha: 0.5),
                padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('STAGE ${_selected + 1} - ${stage.name}', style: _pixel(10, _yellow)),
                          const SizedBox(height: 8),
                          Text(
                            'Mục tiêu: chạy ${(stage.targetMeters / 1000).toStringAsFixed(1)} km · '
                            'tốc độ ${(stage.baseSpeed * 3.6).round()} km/h · 3 mạng',
                            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    _PixelButton(
                      label: 'START',
                      color: _yellow,
                      textColor: _ink,
                      shadow: _pink,
                      width: 112,
                      height: 44,
                      onTap: () => widget.onStart(_selected),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _track(Size size) {
    const node = 60.0;
    final n = turboStages.length;
    Offset center(int i) => Offset(size.width * (i + 0.5) / n, size.height * (i.isEven ? 0.55 : 0.38));
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CustomPaint(size: size, painter: _TrackPainter([for (var i = 0; i < n; i++) center(i)], TurboProgress.stars)),
        for (var i = 0; i < n; i++) _stageNode(i, center(i), node),
      ],
    );
  }

  Widget _stageNode(int i, Offset c, double size) {
    final unlocked = TurboProgress.unlocked(i);
    final stars = TurboProgress.stars[i];
    final boss = i == turboStages.length - 1;
    final selected = i == _selected;
    final color = !unlocked
        ? (boss ? const Color(0xFF8C1F38) : _locked)
        : stars > 0
            ? _green
            : _yellow;
    return Positioned(
      left: c.dx - 60,
      top: c.dy - size / 2 - 26,
      width: 120,
      child: GestureDetector(
        onTap: unlocked ? () => setState(() => _selected = i) : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 20,
              child: selected
                  ? Text('YOU', style: _pixel(9, _pink))
                  : Text(stars > 0 ? '★' * stars + '☆' * (3 - stars) : '',
                      style: const TextStyle(color: _yellow, fontSize: 15, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: _ink, width: 4),
                boxShadow: [
                  BoxShadow(color: selected ? _pink : _ink, offset: const Offset(5, 5)),
                  if (selected) BoxShadow(color: _yellow.withValues(alpha: 0.6), blurRadius: 22, spreadRadius: 2),
                ],
              ),
              child: unlocked
                  ? Text('${i + 1}', style: _pixel(20, stars > 0 ? Colors.white : _ink))
                  : Text(boss ? '💀' : '🔒', style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(height: 10),
            Text(
              turboStages[i].name,
              textAlign: TextAlign.center,
              style: _pixel(7, selected ? _yellow : Colors.white.withValues(alpha: unlocked ? 0.85 : 0.4)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Đường chấm vuông nối các chặng: xanh khi chặng trước đã qua.
class _TrackPainter extends CustomPainter {
  _TrackPainter(this.points, this.stars);
  final List<Offset> points;
  final List<int> stars;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < points.length - 1; i++) {
      final paint = Paint()..color = stars[i] > 0 ? _green : _locked;
      for (var k = 1; k < 6; k++) {
        final p = Offset.lerp(points[i], points[i + 1], k / 6)!;
        canvas.drawRect(Rect.fromCenter(center: p, width: 8, height: 8), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) => true;
}

// ---------------- HUD ----------------

class _Hud extends StatelessWidget {
  const _Hud({required this.game});
  final TurboLaneGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: ValueListenableBuilder<int>(
          valueListenable: game.tick,
          builder: (context, _, __) {
            final l = game.logic;
            return Stack(
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: _PixelBox(
                    border: _cyan,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('SCORE', style: _pixel(8, _cyan)),
                        const SizedBox(height: 6),
                        Text(l.score.toString().padLeft(6, '0'), style: _pixel(16, _yellow)),
                        const SizedBox(height: 6),
                        Text('SPD ${l.kmh}', style: _pixel(8)),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.topCenter,
                  child: _PixelBox(
                    border: _pink,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        'STAGE ${game.stageIndex + 1}   ${(l.distance / 1000).toStringAsFixed(1)}/${(l.stage.targetMeters / 1000).toStringAsFixed(1)}KM',
                        style: _pixel(8),
                      ),
                      const SizedBox(height: 8),
                      _Blocks(count: 10, filled: (l.progress * 10).floor(), color: _pink, width: 18, height: 10),
                    ]),
                  ),
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: _PixelBox(
                    border: _yellow,
                    padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('♥' * l.lives + '♡' * (TurboLaneLogic.maxLives - l.lives),
                          style: const TextStyle(color: _pink, fontSize: 18, fontWeight: FontWeight.w900)),
                      IconButton(
                        onPressed: game.togglePause,
                        icon: Text('II', style: _pixel(12)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ]),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    _PixelButton(label: '<', size: 22, shadow: _cyan, onDown: () => l.steer(-1)),
                    const SizedBox(width: 16),
                    _PixelButton(label: '>', size: 22, shadow: _cyan, onDown: () => l.steer(1)),
                  ]),
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _PixelButton(
                        label: 'BRK',
                        size: 10,
                        color: _locked,
                        onDown: () => l.braking = true,
                        onUp: () => l.braking = false,
                      ),
                      const SizedBox(width: 16),
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        _Blocks(count: 5, filled: (l.nos * 5).ceil(), color: _cyan, width: 17.6, height: 8),
                        const SizedBox(height: 10),
                        _PixelButton(
                          label: 'NOS',
                          size: 16,
                          width: 100,
                          color: l.nosOn ? _cyan : _pink,
                          shadow: _yellow,
                          onDown: () => l.setNos(true),
                          onUp: () => l.setNos(false),
                        ),
                      ]),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------- Pause / kết thúc ----------------

class _PauseMenu extends StatelessWidget {
  const _PauseMenu({required this.game, required this.onQuit});
  final TurboLaneGame game;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return _Dim(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('PAUSED',
            style: _pixel(28, _yellow).copyWith(shadows: const [Shadow(color: _pink, offset: Offset(3, 3))])),
        const SizedBox(height: 28),
        _PixelButton(
            label: 'RESUME', color: _yellow, textColor: _ink, shadow: _pink, width: 180, onTap: game.togglePause),
        const SizedBox(height: 16),
        StatefulBuilder(
          builder: (context, setState) => _PixelButton(
            label: TurboProgress.muted ? 'SOUND OFF' : 'SOUND ON',
            width: 180,
            onTap: () => setState(() => game.setMuted(!TurboProgress.muted)),
          ),
        ),
        const SizedBox(height: 16),
        _PixelButton(label: 'MENU', width: 180, onTap: onQuit),
      ]),
    );
  }
}

class _EndMenu extends StatelessWidget {
  const _EndMenu({required this.game, required this.onMenu, this.onNext});
  final TurboLaneGame game;
  final VoidCallback onMenu;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l = game.logic;
    final cleared = l.status == TurboStatus.cleared;
    return _Dim(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(cleared ? 'STAGE CLEAR!' : 'CRASH!',
            style: _pixel(28, cleared ? _green : _pink)
                .copyWith(shadows: const [Shadow(color: _ink, offset: Offset(4, 4))])),
        const SizedBox(height: 12),
        if (cleared)
          Text('★' * l.stars + '☆' * (3 - l.stars),
              style: const TextStyle(color: _yellow, fontSize: 30, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        _PixelBox(
          border: _cyan,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          child: Column(children: [
            Text('SCORE', style: _pixel(8, _cyan)),
            const SizedBox(height: 8),
            Text(l.score.toString().padLeft(6, '0'), style: _pixel(22, _yellow)),
            const SizedBox(height: 10),
            Text('${(l.distance / 1000).toStringAsFixed(2)}KM   COIN ${l.coins}   HIT ${l.hits}', style: _pixel(8)),
          ]),
        ),
        const SizedBox(height: 22),
        Row(mainAxisSize: MainAxisSize.min, children: [
          _PixelButton(label: 'MENU', width: 120, onTap: onMenu),
          const SizedBox(width: 16),
          _PixelButton(label: 'RETRY', width: 120, color: _yellow, textColor: _ink, shadow: _pink, onTap: game.restart),
          if (cleared && onNext != null) ...[
            const SizedBox(width: 16),
            _PixelButton(label: 'NEXT', width: 120, color: _green, shadow: _yellow, onTap: onNext),
          ],
        ]),
      ]),
    );
  }
}

class _Dim extends StatelessWidget {
  const _Dim({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(color: const Color(0xB3080414), child: Center(child: child));
}

// ---------------- Khối pixel dùng chung ----------------

class _PixelBox extends StatelessWidget {
  const _PixelBox(
      {required this.child, this.border = Colors.white, this.shadow = _ink, this.padding = EdgeInsets.zero});
  final Widget child;
  final Color border;
  final Color shadow;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: _panel,
          border: Border.all(color: border, width: 3),
          boxShadow: [BoxShadow(color: shadow, offset: const Offset(4, 4))],
        ),
        child: child,
      );
}

/// Nút vuông có bóng cứng, lún xuống khi nhấn. [onDown]/[onUp] cho nút giữ (NOS, phanh, lái).
class _PixelButton extends StatefulWidget {
  const _PixelButton({
    required this.label,
    this.onTap,
    this.onDown,
    this.onUp,
    this.size = 12,
    this.width = 64,
    this.height = 64,
    this.color = _panel,
    this.textColor = Colors.white,
    this.shadow = _ink,
  });

  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onDown;
  final VoidCallback? onUp;
  final double size;
  final double width;
  final double height;
  final Color color;
  final Color textColor;
  final Color shadow;

  @override
  State<_PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<_PixelButton> {
  bool _down = false;

  void _set(bool down) {
    if (_down == down) return;
    setState(() => _down = down);
    if (down) {
      HapticFeedback.selectionClick();
      widget.onDown?.call();
    } else {
      widget.onUp?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shift = _down ? 4.0 : 0.0;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) {
        _set(false);
        widget.onTap?.call();
      },
      onPointerCancel: (_) => _set(false),
      child: Transform.translate(
        offset: Offset(shift, shift),
        child: Container(
          width: widget.width,
          height: widget.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.color,
            border: Border.all(color: widget.color == _panel ? Colors.white : _ink, width: 3),
            boxShadow: _down ? null : [BoxShadow(color: widget.shadow, offset: const Offset(4, 4))],
          ),
          child: Text(widget.label, style: _pixel(widget.size, widget.textColor)),
        ),
      ),
    );
  }
}

class _Blocks extends StatelessWidget {
  const _Blocks(
      {required this.count, required this.filled, required this.color, required this.width, required this.height});
  final int count;
  final int filled;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: width,
              height: height,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
              color: i < filled ? color : _locked,
            ),
        ],
      );
}

/// Vạch ngang mờ giả màn hình CRT.
class _Scanlines extends CustomPainter {
  const _Scanlines();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x26000000);
    for (var y = 0.0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), p);
    }
  }

  @override
  bool shouldRepaint(_Scanlines old) => false;
}
