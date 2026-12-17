import 'package:flutter/material.dart';
import 'package:learnflutter/app/theme/app_colors.dart';
import 'package:learnflutter/app/theme/app_text_style.dart';

/// Badge đếm trên góc widget: nảy khi số thay đổi, có kiểu chấm ([AppBadge.dot]),
/// screen reader đọc "N thông báo".
class AppBadge extends StatelessWidget {
  final Widget child;
  final int count;
  final bool showZero;
  final int maxCount;
  final Color? color;
  final bool _dot;

  /// Spoken after the count, e.g. "3 thông báo".
  final String semanticNoun;

  const AppBadge({
    super.key,
    required this.child,
    this.count = 0,
    this.showZero = false,
    this.maxCount = 99,
    this.color,
    this.semanticNoun = 'thông báo',
  }) : _dot = false;

  /// Small dot without a number ("has something new").
  const AppBadge.dot({
    super.key,
    required this.child,
    bool visible = true,
    this.color,
    this.semanticNoun = 'mới',
  })  : _dot = true,
        count = visible ? 1 : 0,
        showZero = false,
        maxCount = 99;

  bool get _visible => count > 0 || showZero;

  String get _label => count > maxCount ? '$maxCount+' : '$count';

  @override
  Widget build(BuildContext context) {
    final badgeColor = color ?? AppColors.red;
    return Semantics(
      label: _visible ? (_dot ? semanticNoun : '$_label $semanticNoun') : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          Positioned(
            top: _dot ? -2 : -4,
            right: _dot ? -2 : -4,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => ScaleTransition(
                scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
                child: c,
              ),
              child: !_visible
                  ? const SizedBox.shrink(key: ValueKey('none'))
                  : _dot
                      ? Container(
                          key: const ValueKey('dot'),
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: badgeColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        )
                      : Container(
                          // Keyed by the label so every change pops.
                          key: ValueKey(_label),
                          constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Center(
                            child: Text(
                              _label,
                              style: AppTextStyles.textStyleManrope(
                                AppColors.white,
                                10,
                                FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
