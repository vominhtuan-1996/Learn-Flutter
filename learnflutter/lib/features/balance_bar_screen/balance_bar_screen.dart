import 'package:flutter/material.dart';
import 'package:learnflutter/core/utils/vn_format.dart';
import 'package:learnflutter/shared/widgets/display/balance_bar.dart';
import 'package:learnflutter/shared/widgets/navigation/tab_container.dart';

class _Account {
  const _Account({
    required this.name,
    required this.icon,
    required this.info,
    required this.transactions,
    required this.funds,
  });

  final String name;
  final IconData icon;
  final BalanceInfo info;
  final List<(IconData, String, int)> transactions;

  /// Name, saved so far, goal.
  final List<(String, int, int)> funds;
}

const _accounts = [
  _Account(
    name: 'Ví chính',
    icon: Icons.account_balance_wallet_rounded,
    info: BalanceInfo(id: 'main', balance: 12450000, funds: 8000000),
    transactions: [
      (Icons.work_rounded, 'Lương tháng 12', 18500000),
      (Icons.restaurant_rounded, 'Ăn trưa', -65000),
      (Icons.bolt_rounded, 'Tiền điện', -842000),
      (Icons.local_cafe_rounded, 'Cà phê', -45000),
      (Icons.shopping_bag_rounded, 'Mua sắm', -1290000),
    ],
    funds: [('Du lịch Đà Lạt', 5000000, 8000000), ('Quỹ khẩn cấp', 3000000, 20000000)],
  ),
  _Account(
    name: 'Tiết kiệm',
    icon: Icons.savings_rounded,
    info: BalanceInfo(id: 'savings', balance: 250000000, funds: 45500000),
    transactions: [
      (Icons.savings_rounded, 'Gửi tiết kiệm', 20000000),
      (Icons.percent_rounded, 'Lãi tháng 12', 1145000),
    ],
    funds: [('Mua xe', 38000000, 60000000), ('Học phí', 7500000, 15000000)],
  ),
  _Account(
    name: 'Đầu tư',
    icon: Icons.show_chart_rounded,
    info: BalanceInfo(id: 'invest', balance: 3750000, funds: 96200000),
    transactions: [
      (Icons.trending_up_rounded, 'Cổ tức', 2300000),
      (Icons.trending_down_rounded, 'Mua chứng chỉ quỹ', -10000000),
    ],
    funds: [('Quỹ cổ phiếu', 71200000, 100000000), ('Quỹ trái phiếu', 25000000, 50000000)],
  ),
];

class BalanceBarScreen extends StatefulWidget {
  const BalanceBarScreen({super.key});

  @override
  State<BalanceBarScreen> createState() => _BalanceBarScreenState();
}

class _BalanceBarScreenState extends State<BalanceBarScreen> with SingleTickerProviderStateMixin {
  static const int _amount = 500000;
  static const double _swipeVelocity = 300;

  late final _tabs = TabController(length: _accounts.length, vsync: this)
    ..addListener(_onTabChanged);
  final _current = [..._accounts];
  BalanceSide _side = BalanceSide.balance;

  _Account get _account => _current[_tabs.index];

  void _onTabChanged() => setState(() {});

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  /// Swiping the list moves to the neighbouring account.
  void _onSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < _swipeVelocity) return;
    final next = _tabs.index + (velocity < 0 ? 1 : -1);
    if (next >= 0 && next < _tabs.length) _tabs.animateTo(next);
  }

  /// The old list is gone before the new one appears, so their texts never overlap.
  static Widget _fadeThrough(Widget child, Animation<double> animation) {
    final visible = CurvedAnimation(parent: animation, curve: const Interval(0.5, 1));
    return FadeTransition(
      opacity: visible,
      child: SlideTransition(
        position: visible.drive(Tween(begin: const Offset(0, 0.03), end: Offset.zero)),
        child: child,
      ),
    );
  }

  void _receive() => _record((Icons.south_west_rounded, 'Nhận tiền', _amount));

  void _spend() => _record((Icons.north_east_rounded, 'Chi tiêu', -_amount));

  void _moveToFund() => _record((Icons.flag_rounded, 'Chuyển vào quỹ', -_amount), toFunds: _amount);

  void _record((IconData, String, int) transaction, {int toFunds = 0}) {
    final account = _account;
    final (name, saved, goal) = account.funds.first;
    setState(() {
      _current[_tabs.index] = _Account(
        name: account.name,
        icon: account.icon,
        info: account.info.copyWith(
          balance: account.info.balance + transaction.$3,
          funds: account.info.funds + toFunds,
        ),
        transactions: [transaction, ...account.transactions],
        funds: [(name, saved + toFunds, goal), ...account.funds.skip(1)],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final canPay = _account.info.balance >= _amount;
    return Scaffold(
      appBar: AppBar(title: const Text('Balance Bar')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
              child: BalanceBarView(
                info: _account.info,
                selected: _side,
                onSideTap: (side) => setState(() => _side = side),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.south_west_rounded),
                  label: const Text('Nhận'),
                  onPressed: _receive,
                ),
                ActionChip(
                  avatar: const Icon(Icons.north_east_rounded),
                  label: const Text('Chi'),
                  onPressed: canPay ? _spend : null,
                ),
                ActionChip(
                  avatar: const Icon(Icons.flag_rounded),
                  label: const Text('Vào quỹ'),
                  onPressed: canPay ? _moveToFund : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GestureDetector(
                onHorizontalDragEnd: _onSwipe,
                child: TabContainer(
                  controller: _tabs,
                  tabEdge: TabEdge.top,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  color: colors.surfaceContainerHighest,
                  transitionBuilder: _fadeThrough,
                  selectedTextStyle: TextStyle(
                    color: colors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedTextStyle: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  tabs: [
                    for (final (index, account) in _current.indexed)
                      _AccountTab(account: account, isSelected: index == _tabs.index),
                  ],
                  children: [
                    for (final account in _current)
                      _side == BalanceSide.balance
                          ? _TransactionList(transactions: account.transactions)
                          : _FundList(funds: account.funds),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountTab extends StatelessWidget {
  const _AccountTab({required this.account, required this.isSelected});

  final _Account account;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Shrinks on narrow phones and with large system fonts.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              account.icon,
              size: 18,
              color: isSelected ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(account.name),
          ],
        ),
      ),
    );
  }
}

class _TransactionList extends StatelessWidget {
  const _TransactionList({required this.transactions});

  final List<(IconData, String, int)> transactions;

  @override
  Widget build(BuildContext context) => ListView(
        // Several lists are mounted at once; none may claim the screen's scroll controller.
        primary: false,
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final (icon, title, amount) in transactions)
            ListTile(
              leading: Icon(icon),
              title: Text(title),
              trailing: Text(
                '${amount > 0 ? '+' : ''}${formatAmount(amount)} ₫',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: amount > 0 ? Colors.green : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
        ],
      );
}

class _FundList extends StatelessWidget {
  const _FundList({required this.funds});

  final List<(String, int, int)> funds;

  @override
  Widget build(BuildContext context) => ListView(
        primary: false,
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final (name, saved, goal) in funds)
            ListTile(
              leading: const Icon(Icons.flag_rounded),
              title: Text(name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (saved / goal).clamp(0.0, 1.0),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 6),
                  Text('${formatAmount(saved)} / ${formatAmount(goal)} ₫'),
                ],
              ),
            ),
        ],
      );
}
