import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:learnflutter/shared/widgets/display/balance_bar.dart';

class SliverMenuAction {
  const SliverMenuAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Header that folds its search field and quick actions into one toolbar row, above a balance
/// bar that always stays visible.
class SliverMenuHeaderDelegate extends SliverPersistentHeaderDelegate {
  const SliverMenuHeaderDelegate({
    required this.topPadding,
    required this.balance,
    required this.actions,
    required this.search,
    required this.onSearchTap,
    this.notificationCount = 0,
    this.onNotificationTap,
  });

  static const double _toolbarHeight = 56;
  static const double _actionsHeight = 96;
  static const double _balanceHeight = 80;
  static const double _bottomGap = 12;
  static const double _buttonSize = 48;

  final double topPadding;
  final BalanceInfo balance;
  final List<SliverMenuAction> actions;

  /// Field shown while expanded. Stays mounted so it keeps its text and focus.
  final Widget search;

  /// The search icon, shown in place of the field while collapsed, was tapped.
  final VoidCallback onSearchTap;
  final int notificationCount;
  final VoidCallback? onNotificationTap;

  @override
  double get minExtent => topPadding + _toolbarHeight + _balanceHeight + _bottomGap;

  @override
  double get maxExtent => minExtent + _actionsHeight;

  @override
  OverScrollHeaderStretchConfiguration get stretchConfiguration =>
      OverScrollHeaderStretchConfiguration();

  @override
  bool shouldRebuild(SliverMenuHeaderDelegate oldDelegate) => true;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    // 0 = expanded, 1 = collapsed.
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final canPop = Navigator.of(context).canPop();

    return IconTheme.merge(
      data: const IconThemeData(color: Colors.white),
      child: Material(
        color: Colors.transparent,
        elevation: overlapsContent ? 6 : 0,
        child: LayoutBuilder(
          builder: (_, constraints) {
            final width = constraints.maxWidth;
            final left = canPop ? _buttonSize : 8.0;
            return Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _HeaderPainter(t))),
                if (canPop)
                  Positioned(
                    left: 0,
                    top: topPadding + (_toolbarHeight - _buttonSize) / 2,
                    child: const BackButton(color: Colors.white),
                  ),
                Positioned(
                  left: left,
                  right: _buttonSize + 4,
                  top: topPadding,
                  height: _toolbarHeight,
                  child: _buildSearch(t),
                ),
                Positioned(
                  right: 0,
                  top: topPadding + (_toolbarHeight - _buttonSize) / 2,
                  child: _buildBell(),
                ),
                for (final (index, action) in actions.indexed)
                  _buildAction(action, index, t, width, left + _buttonSize),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: _bottomGap,
                  height: _balanceHeight,
                  child: BalanceBarView(
                    info: balance,
                    balanceColors: const [Color(0xFF4A1033), Color(0xFF240617)],
                    fundsColors: const [Color(0xFF9A3412), Color(0xFF5B1A0A)],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearch(double t) {
    final fieldOpacity = (1 - t * 2).clamp(0.0, 1.0);
    final iconOpacity = (t * 2 - 1).clamp(0.0, 1.0);
    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        ExcludeSemantics(
          excluding: fieldOpacity == 0,
          child: IgnorePointer(
            ignoring: fieldOpacity < 0.5,
            child: Opacity(opacity: fieldOpacity, child: search),
          ),
        ),
        if (iconOpacity > 0)
          Opacity(
            opacity: iconOpacity,
            child: IconButton(
              tooltip: 'Tìm kiếm',
              icon: const Icon(Icons.search_rounded),
              color: Colors.white,
              onPressed: onSearchTap,
            ),
          ),
      ],
    );
  }

  Widget _buildBell() => IconButton(
        tooltip: 'Thông báo',
        color: Colors.white,
        onPressed: onNotificationTap,
        icon: Badge(
          isLabelVisible: notificationCount > 0,
          label: Text('$notificationCount'),
          child: const Icon(Icons.notifications_rounded),
        ),
      );

  /// Slides one action from its place in the row to its slot in the toolbar.
  Widget _buildAction(
    SliverMenuAction action,
    int index,
    double t,
    double width,
    double toolbarStart,
  ) {
    final move = Curves.easeInOut.transform(t);
    final expandedCell = width / actions.length;
    final collapsedCell = (width - toolbarStart - _buttonSize) / actions.length;
    final cell = lerpDouble(expandedCell, collapsedCell, move)!;
    final centerX = lerpDouble(
      expandedCell * (index + 0.5),
      toolbarStart + collapsedCell * (index + 0.5),
      move,
    )!;
    final top = lerpDouble(
      topPadding + _toolbarHeight + 8,
      topPadding + (_toolbarHeight - _buttonSize) / 2,
      move,
    )!;
    final labelOpacity = (1 - t * 2.5).clamp(0.0, 1.0);

    return Positioned(
      left: centerX - cell / 2,
      top: top,
      width: cell,
      child: Semantics(
        button: true,
        label: action.label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: action.onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: _buttonSize,
                child: Center(
                  child: Container(
                    width: math.min(cell - 4, lerpDouble(48, 36, move)!),
                    height: lerpDouble(48, 36, move),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: lerpDouble(0.22, 0.14, move)),
                      borderRadius: BorderRadius.circular(lerpDouble(16, 12, move)!),
                    ),
                    child: Icon(action.icon, size: lerpDouble(26, 20, move)),
                  ),
                ),
              ),
              if (labelOpacity > 0)
                Opacity(
                  opacity: labelOpacity,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4, left: 2, right: 2),
                    child: Text(
                      action.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: const TextScaler.linear(1), // The header has a fixed height.
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderPainter extends CustomPainter {
  const _HeaderPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final glow = Paint()..color = Colors.white.withValues(alpha: 0.09 * (1 - t * 0.6));
    canvas
      ..clipRect(rect)
      ..drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEA580C), Color(0xFFB91C1C)],
          ).createShader(rect),
      )
      // Drift upwards a little as the header folds.
      ..drawCircle(Offset(size.width * 0.88, 30 - 40 * t), size.width * 0.34, glow)
      ..drawCircle(Offset(size.width * 0.12, size.height - 20 * t), size.width * 0.28, glow);
  }

  @override
  bool shouldRepaint(_HeaderPainter oldDelegate) => oldDelegate.t != t;
}
