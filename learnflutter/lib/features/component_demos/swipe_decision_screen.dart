import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// Demo bộ thẻ quẹt: phải = duyệt, trái = từ chối. Có nút bấm, hoàn tác và lịch sử.
class SwipeDecisionScreen extends StatefulWidget {
  const SwipeDecisionScreen({super.key});

  @override
  State<SwipeDecisionScreen> createState() => _SwipeDecisionScreenState();
}

class _Request {
  const _Request(this.name, this.title, this.detail, this.icon, this.color);
  final String name;
  final String title;
  final String detail;
  final IconData icon;
  final Color color;
}

const _seed = [
  _Request('Nguyễn An', 'Nghỉ phép 2 ngày', '26–27/12 · Việc gia đình', Icons.beach_access, Color(0xFF0EA5E9)),
  _Request('Trần Bình', 'Tạm ứng 3.000.000đ', 'Công tác Đà Nẵng', Icons.payments, Color(0xFFF59E0B)),
  _Request('Lê Chi', 'Làm việc từ xa', 'Thứ 6 hằng tuần', Icons.home_work, Color(0xFF8B5CF6)),
  _Request('Phạm Dũng', 'Mua màn hình 27"', 'Thiết bị cho team design', Icons.monitor, Color(0xFF10B981)),
  _Request('Võ Em', 'Đổi ca trực', 'Đổi ca tối 24/12 với Hà', Icons.swap_horiz, Color(0xFFEF4444)),
  _Request('Đỗ Giang', 'Đăng ký khoá học', 'Flutter nâng cao · 6 buổi', Icons.school, Color(0xFF6366F1)),
];

class _SwipeDecisionScreenState extends State<SwipeDecisionScreen> {
  final _deck = GlobalKey<SwipeDeckState<_Request>>();
  final _queue = [..._seed];
  final _history = <(_Request, bool)>[];

  void _onSwiped(_Request r, bool accepted) => setState(() {
        _queue.remove(r);
        _history.add((r, accepted));
      });

  void _undo() {
    if (_history.isEmpty) return;
    final (r, accepted) = _history.removeLast();
    setState(() => _queue.insert(0, r));
    _deck.currentState?.animateIn(fromRight: accepted);
  }

  @override
  Widget build(BuildContext context) {
    final accepted = _history.where((h) => h.$2).length;
    final busy = _deck.currentState?.isAnimating ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('Swipe duyệt / từ chối')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  _Counter(icon: Icons.close, color: Colors.red, value: _history.length - accepted),
                  const Spacer(),
                  Text('Còn ${_queue.length}', style: Theme.of(context).textTheme.labelLarge),
                  const Spacer(),
                  _Counter(icon: Icons.check, color: Colors.green, value: accepted),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: _queue.isEmpty
                    ? _Empty(
                        onReset: () => setState(() {
                              _queue
                                ..clear()
                                ..addAll(_seed);
                              _history.clear();
                            }))
                    : SwipeDeck<_Request>(
                        key: _deck,
                        items: _queue,
                        onSwiped: _onSwiped,
                        cardBuilder: (_, r) => _RequestCard(request: r),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RoundButton(
                    icon: Icons.close,
                    color: Colors.red,
                    onTap: _queue.isEmpty || busy ? null : () => _deck.currentState?.swipe(accept: false),
                  ),
                  const SizedBox(width: 20),
                  _RoundButton(
                    icon: Icons.undo,
                    color: Colors.blueGrey,
                    small: true,
                    onTap: _history.isEmpty || busy ? null : _undo,
                  ),
                  const SizedBox(width: 20),
                  _RoundButton(
                    icon: Icons.check,
                    color: Colors.green,
                    onTap: _queue.isEmpty || busy ? null : () => _deck.currentState?.swipe(accept: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bộ thẻ quẹt. Thẻ đầu [items].first nằm trên cùng.
/// Quẹt quá [threshold] chiều rộng hoặc vẩy nhanh hơn [flingVelocity] thì bay ra; không thì bật về bằng spring.
class SwipeDeck<T> extends StatefulWidget {
  const SwipeDeck({
    super.key,
    required this.items,
    required this.cardBuilder,
    required this.onSwiped,
    this.threshold = 0.3,
    this.flingVelocity = 800,
    this.visibleCards = 3,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item) cardBuilder;

  /// accepted = true khi quẹt phải.
  final void Function(T item, bool accepted) onSwiped;
  final double threshold;
  final double flingVelocity;
  final int visibleCards;

  @override
  State<SwipeDeck<T>> createState() => SwipeDeckState<T>();
}

class SwipeDeckState<T> extends State<SwipeDeck<T>> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this)..addListener(_tick);
  Offset _drag = Offset.zero;
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;
  double _width = 1;
  bool _pastThreshold = false;

  bool get isAnimating => _anim.isAnimating;

  void _tick() => setState(() => _drag = Offset.lerp(_from, _to, _anim.value)!);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  // -1 (từ chối) .. 1 (duyệt), theo ngưỡng.
  double get _progress => (_drag.dx / (_width * widget.threshold)).clamp(-1.0, 1.0);

  /// Bay thẻ trên cùng ra, dùng cho nút bấm.
  Future<void> swipe({required bool accept}) => _flyOut(accept, 0);

  /// Thẻ vừa được đưa lại vào đầu danh sách (hoàn tác): bay vào từ cạnh tương ứng.
  void animateIn({required bool fromRight}) {
    _drag = Offset((fromRight ? 1.5 : -1.5) * _width, 0);
    _animate(Offset.zero, _spring(0));
  }

  Simulation _spring(double velocity) =>
      SpringSimulation(const SpringDescription(mass: 1, stiffness: 300, damping: 22), 0, 1, velocity);

  TickerFuture _animate(Offset to, Simulation sim) {
    _from = _drag;
    _to = to;
    return _anim.animateWith(sim);
  }

  Future<void> _flyOut(bool accept, double velocityX) async {
    if (widget.items.isEmpty || _anim.isAnimating) return;
    final item = widget.items.first;
    HapticFeedback.mediumImpact();
    final target = Offset((accept ? 1.6 : -1.6) * _width, _drag.dy + velocityX.abs() * 0.05);
    _from = _drag;
    _to = target;
    await _anim
        .animateTo(1, duration: const Duration(milliseconds: 260), curve: Curves.easeOut)
        .orCancel
        .catchError((_) {});
    _anim.value = 0;
    if (!mounted) return;
    setState(() {
      _drag = Offset.zero;
      _pastThreshold = false;
    });
    widget.onSwiped(item, accept);
  }

  void _onUpdate(DragUpdateDetails d) {
    if (_anim.isAnimating) return;
    setState(() => _drag += d.delta);
    final past = _progress.abs() >= 1;
    if (past != _pastThreshold) {
      _pastThreshold = past;
      HapticFeedback.selectionClick();
    }
  }

  void _onEnd(DragEndDetails d) {
    if (_anim.isAnimating) return;
    final vx = d.velocity.pixelsPerSecond.dx;
    if (_progress.abs() >= 1 || vx.abs() > widget.flingVelocity) {
      // Vẩy ngược chiều kéo thì theo chiều vẩy.
      final accept = vx.abs() > widget.flingVelocity ? vx > 0 : _drag.dx > 0;
      _flyOut(accept, vx);
    } else {
      _pastThreshold = false;
      final speed = d.velocity.pixelsPerSecond.distance / math.max(_drag.distance, 1);
      _animate(Offset.zero, _spring(speed));
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      _width = c.maxWidth;
      final n = math.min(widget.visibleCards, widget.items.length);
      final p = _progress.abs();
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = n - 1; i >= 1; i--)
            // Thẻ phía sau tiến lên dần theo mức kéo thẻ trên.
            _behind(widget.items[i], i - p),
          if (n > 0) _top(widget.items.first),
        ],
      );
    });
  }

  Widget _behind(T item, double depth) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Transform.translate(
          offset: Offset(0, 14 * depth),
          child: Transform.scale(
            scale: 1 - 0.05 * depth,
            alignment: Alignment.bottomCenter,
            child: widget.cardBuilder(context, item),
          ),
        ),
      ),
    );
  }

  Widget _top(T item) {
    final angle = (_drag.dx / _width) * 0.35;
    final accept = _progress.clamp(0.0, 1.0);
    final deny = (-_progress).clamp(0.0, 1.0);
    return Positioned.fill(
      child: GestureDetector(
        onPanUpdate: _onUpdate,
        onPanEnd: _onEnd,
        child: Transform.translate(
          offset: _drag,
          child: Transform.rotate(
            angle: angle,
            alignment: const Alignment(0, 1.5), // xoay quanh điểm dưới thẻ như cầm tay
            child: Stack(
              children: [
                Positioned.fill(child: widget.cardBuilder(context, item)),
                Positioned(top: 28, left: 24, child: _Stamp('DUYỆT', Colors.green, -0.25, accept)),
                Positioned(top: 28, right: 24, child: _Stamp('TỪ CHỐI', Colors.red, 0.25, deny)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp(this.text, this.color, this.angle, this.opacity);
  final String text;
  final Color color;
  final double angle;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Transform.rotate(
        angle: angle,
        child: Transform.scale(
          scale: 0.8 + 0.2 * opacity,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: color, width: 4),
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                Text(text, style: TextStyle(color: color, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 2)),
          ),
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request});
  final _Request request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [r.color, Color.lerp(r.color, Colors.black, 0.45)!],
        ),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 8))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Spacer(),
            Icon(r.icon, color: Colors.white, size: 72),
            const SizedBox(height: 16),
            Text(r.title, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(r.detail, style: const TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 20),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white24,
                  child: Text(r.name.characters.first, style: const TextStyle(color: Colors.white)),
                ),
                const SizedBox(width: 10),
                Text(r.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.color, required this.onTap, this.small = false});
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 48.0 : 64.0;
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: const CircleBorder(),
        elevation: 4,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: Icon(icon, color: color, size: size * 0.5)),
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.icon, required this.color, required this.value});
  final IconData icon;
  final Color color;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(width: 4),
      Text('$value', style: TextStyle(color: color, fontWeight: FontWeight.w700)),
    ]);
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onReset});
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.inbox, size: 64, color: Colors.grey),
        const SizedBox(height: 12),
        const Text('Đã xử lý hết yêu cầu'),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: onReset, icon: const Icon(Icons.refresh), label: const Text('Làm lại')),
      ]),
    );
  }
}
