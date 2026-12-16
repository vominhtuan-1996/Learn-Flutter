import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

class AppOnboardingPage {
  const AppOnboardingPage({
    required this.title,
    required this.description,
    required this.icon,
    this.color = const Color(0xFF2563EB),
  });

  final String title;
  final String description;
  final IconData icon;

  /// Màu chủ đạo của trang — nền và nút chuyển màu mượt giữa các trang.
  final Color color;
}

/// Dialog giới thiệu tính năng nhiều trang:
/// - Vuốt ngang; minh hoạ parallax (vệt sáng nền trôi chậm, icon trôi nhanh + bồng bềnh).
/// - Màu nền / nút nội suy theo vị trí vuốt, chấm trang dãn thành viên thuốc.
/// - "Bỏ qua" / "Tiếp" → trang cuối "Bắt đầu".
///
/// Trả về `true` khi xem hết và bấm "Bắt đầu", `false` khi bỏ qua.
class AppOnboardingDialog extends StatefulWidget {
  const AppOnboardingDialog({
    super.key,
    required this.pages,
    this.skipText = 'Bỏ qua',
    this.nextText = 'Tiếp',
    this.doneText = 'Bắt đầu',
    this.haptics = true,
  }) : assert(pages.length > 0);

  final List<AppOnboardingPage> pages;
  final String skipText;
  final String nextText;
  final String doneText;
  final bool haptics;

  @override
  State<AppOnboardingDialog> createState() => _AppOnboardingDialogState();
}

class _AppOnboardingDialogState extends State<AppOnboardingDialog>
    with SingleTickerProviderStateMixin {
  final _pager = PageController();
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  double _page = 0;
  bool _reduceMotion = false;

  int get _index => _page.round().clamp(0, widget.pages.length - 1);
  bool get _isLast => _index == widget.pages.length - 1;

  @override
  void initState() {
    super.initState();
    _pager.addListener(() => setState(() => _page = _pager.page ?? 0));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _pager.dispose();
    _float.dispose();
    super.dispose();
  }

  /// Colour interpolated between the two pages around the current scroll offset.
  Color get _color {
    final i = _page.floor().clamp(0, widget.pages.length - 1);
    final j = math.min(i + 1, widget.pages.length - 1);
    return Color.lerp(widget.pages[i].color, widget.pages[j].color, _page - i)!;
  }

  void _next() {
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    if (_isLast) {
      Navigator.of(context).pop(true);
      return;
    }
    final target = _index + 1;
    if (_reduceMotion) {
      _pager.jumpToPage(target);
    } else {
      _pager.animateToPage(
        target,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final color = _color;

    return DialogSurface(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 380,
            child: PageView.builder(
              controller: _pager,
              itemCount: widget.pages.length,
              onPageChanged: (_) => DialogFeedback.haptic(
                DialogHaptic.selection,
                enabled: widget.haptics,
              ),
              itemBuilder: (_, i) => _buildPage(i, text, muted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              children: [
                _dots(color, muted),
                const SizedBox(height: 18),
                Row(
                  children: [
                    AnimatedOpacity(
                      opacity: _isLast ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: TextButton(
                        onPressed: _isLast
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: Text(widget.skipText,
                            style: TextStyle(color: muted)),
                      ),
                    ),
                    const Spacer(),
                    // Button widens into "Bắt đầu" on the last page.
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      width: _isLast ? 160 : 110,
                      child: FilledButton(
                        onPressed: _next,
                        style: FilledButton.styleFrom(
                          backgroundColor: color,
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Row(
                            key: ValueKey(_isLast),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  _isLast ? widget.doneText : widget.nextText,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                _isLast
                                    ? Icons.rocket_launch_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPage(int i, Color text, Color muted) {
    final page = widget.pages[i];
    // -1..1: how far this page is from centre (0 = fully shown).
    final offset = (i - _page).clamp(-1.0, 1.0);
    final fade = 1 - offset.abs();

    return LayoutBuilder(
      builder: (context, c) => Column(
        children: [
          SizedBox(
            height: 250,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Background glow drifts slowly (parallax depth 0.3).
                Transform.translate(
                  offset: Offset(offset * c.maxWidth * 0.3, 0),
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          page.color.withValues(alpha: 0.35),
                          page.color.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Orbit dots at middle depth.
                Transform.translate(
                  offset: Offset(offset * c.maxWidth * 0.6, 0),
                  child: AnimatedBuilder(
                    animation: _float,
                    builder: (_, __) => CustomPaint(
                      size: const Size.square(180),
                      painter: _OrbitPainter(
                        _reduceMotion ? 0 : _float.value,
                        page.color,
                      ),
                    ),
                  ),
                ),
                // Icon card moves fastest and floats.
                AnimatedBuilder(
                  animation: _float,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(
                      offset * c.maxWidth * 0.9,
                      _reduceMotion
                          ? 0
                          : math.sin(_float.value * math.pi * 2) * 6,
                    ),
                    child: child,
                  ),
                  child: Transform.rotate(
                    angle: offset * 0.3,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.lerp(page.color, Colors.white, 0.25)!,
                            page.color,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: page.color.withValues(alpha: 0.4),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Icon(page.icon, size: 54, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(offset * 40, 0),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    Text(
                      page.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      page.description,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: muted, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dots(Color color, Color muted) {
    return Semantics(
      label: 'Trang ${_index + 1} / ${widget.pages.length}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < widget.pages.length; i++)
            Builder(builder: (_) {
              // Width follows scroll position continuously.
              final active = (1 - (i - _page).abs()).clamp(0.0, 1.0);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: 8 + 18 * active,
                height: 8,
                decoration: BoxDecoration(
                  color:
                      Color.lerp(muted.withValues(alpha: 0.3), color, active),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Small dots orbiting the icon card.
class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 5; i++) {
      final a = t * math.pi * 2 + i * math.pi * 2 / 5;
      final r = size.width / 2 * (0.8 + 0.12 * math.sin(a * 2));
      canvas.drawCircle(
        c + Offset(math.cos(a) * r, math.sin(a) * r * 0.55),
        3 + (i % 3).toDouble(),
        Paint()..color = color.withValues(alpha: 0.35 + 0.1 * (i % 3)),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.t != t || old.color != color;
}
