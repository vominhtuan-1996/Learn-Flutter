import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tab dạng segmented với **viên nền trượt** theo tab được chọn (spring nhẹ),
/// màu chữ chuyển mượt, rung khi đổi tab. Hỗ trợ icon tuỳ chọn.
class AppSegmentedTabs extends StatelessWidget {
  const AppSegmentedTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.icons,
    this.color,
    this.height = 44,
    this.haptics = true,
  }) : assert(icons == null || icons.length == tabs.length);

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<IconData>? icons;

  /// Pill colour — defaults to the theme primary.
  final Color? color;
  final double height;
  final bool haptics;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pill = color ?? scheme.primary;
    final n = tabs.length;
    // -1..1 alignment for the selected slot.
    final align = n == 1 ? 0.0 : -1 + 2 * selectedIndex / (n - 1);

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(height),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: Alignment(align, 0),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: pill,
                  borderRadius: BorderRadius.circular(height),
                  boxShadow: [
                    BoxShadow(
                        color: pill.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 3)),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selectedIndex,
                    label: tabs[i],
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i == selectedIndex) return;
                        if (haptics) HapticFeedback.selectionClick();
                        onChanged(i);
                      },
                      child: Center(
                        child: TweenAnimationBuilder<Color?>(
                          tween: ColorTween(
                            end: i == selectedIndex
                                ? Colors.white
                                : scheme.onSurface.withValues(alpha: 0.7),
                          ),
                          duration: const Duration(milliseconds: 200),
                          builder: (_, c, __) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icons != null) ...[
                                Icon(icons![i], size: 18, color: c),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  tabs[i],
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: c, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
