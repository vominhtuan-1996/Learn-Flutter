import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/display/app_animated_amount.dart';
import 'package:learnflutter/shared/widgets/display/invisible_ink.dart';

class BalanceInfo {
  const BalanceInfo({
    required this.balance,
    required this.funds,
    this.id = '',
    this.balanceLabel = 'Số dư',
    this.fundsLabel = 'Quỹ của tôi',
  });

  final int balance;
  final int funds;

  /// Account the amounts belong to. A change within one id counts as a transaction.
  final String id;
  final String balanceLabel;
  final String fundsLabel;

  BalanceInfo copyWith({int? balance, int? funds}) => BalanceInfo(
        balance: balance ?? this.balance,
        funds: funds ?? this.funds,
        id: id,
        balanceLabel: balanceLabel,
        fundsLabel: fundsLabel,
      );
}

enum BalanceSide { balance, funds }

/// Balance and funds side by side. Draws no background of its own unless given a [decoration].
class BalanceBar extends StatelessWidget {
  const BalanceBar({
    super.key,
    required this.info,
    this.isHidden = false,
    this.onToggleHidden,
    this.onSideTap,
    this.split = 0.5,
    this.foregroundColor,
    this.decoration,
    this.contentPadding = const EdgeInsets.symmetric(horizontal: 16),
  }) : assert(split > 0 && split < 1);

  static const double height = 60;

  final BalanceInfo info;

  /// Covers the digits, for the eye and for screen readers.
  final bool isHidden;

  /// Shows the eye button when set.
  final VoidCallback? onToggleHidden;
  final ValueChanged<BalanceSide>? onSideTap;

  /// Share of the width given to the balance.
  final double split;
  final Color? foregroundColor;
  final Decoration? decoration;
  final EdgeInsets contentPadding;

  @override
  Widget build(BuildContext context) {
    final color = foregroundColor ?? Theme.of(context).colorScheme.onSurface;
    return Container(
      height: height,
      decoration: decoration,
      child: LayoutBuilder(
        builder: (_, constraints) => Row(
          children: [
            SizedBox(
              width: constraints.maxWidth * split,
              child: _buildSide(
                side: BalanceSide.balance,
                label: info.balanceLabel,
                amount: info.balance,
                color: color,
                trailing: onToggleHidden == null ? null : _buildEye(color),
              ),
            ),
            Expanded(
              child: _buildSide(
                side: BalanceSide.funds,
                label: info.fundsLabel,
                amount: info.funds,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEye(Color color) => IconButton(
        tooltip: isHidden ? 'Hiện số dư' : 'Ẩn số dư',
        icon: Icon(isHidden ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20),
        color: color,
        onPressed: onToggleHidden,
      );

  Widget _buildSide({
    required BalanceSide side,
    required String label,
    required int amount,
    required Color color,
    Widget? trailing,
  }) {
    final amountStyle = TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onSideTap == null ? null : () => onSideTap!(side),
      child: Padding(
        padding: contentPadding,
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                // Long amounts and large system fonts shrink instead of overflowing.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      InvisibleInk(
                        isHidden: isHidden,
                        color: color,
                        child: AppAnimatedAmount(value: amount, style: amountStyle),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }
}
