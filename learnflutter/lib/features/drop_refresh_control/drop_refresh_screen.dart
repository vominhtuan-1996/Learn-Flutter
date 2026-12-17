import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/lists/refresh_drop_control.dart';

class DropRefreshScreen extends StatefulWidget {
  const DropRefreshScreen({super.key});

  @override
  State<DropRefreshScreen> createState() => _DropRefreshScreenState();
}

class _DropRefreshScreenState extends State<DropRefreshScreen> {
  static const double _showButtonAfter = 400;

  final _scroll = ScrollController();
  int _latest = 20;
  bool _simulatesError = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Stands in for a request that brings three new items.
  Future<void> _refresh() async {
    final fails = _simulatesError;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (fails) throw Exception('Simulated error');
    if (mounted) setState(() => _latest += 3);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Drop Refresh')),
      floatingActionButton: ListenableBuilder(
        listenable: _scroll,
        builder: (_, child) => AnimatedScale(
          scale: _scroll.hasClients && _scroll.offset > _showButtonAfter ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: child,
        ),
        child: FloatingActionButton(
          tooltip: 'Lên đầu danh sách',
          onPressed: () => _scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
          ),
          child: const Icon(Icons.arrow_upward_rounded),
        ),
      ),
      body: DropWaterRefresh(
        controller: _scroll,
        onRefresh: _refresh,
        slivers: [
          SliverToBoxAdapter(
            child: SwitchListTile(
              title: const Text('Giả lập lỗi mạng'),
              subtitle: const Text('Kéo xuống để làm mới'),
              value: _simulatesError,
              onChanged: (value) => setState(() => _simulatesError = value),
            ),
          ),
          SliverList.builder(
            itemCount: _latest,
            itemBuilder: (_, index) {
              final number = _latest - index;
              return ListTile(
                key: ValueKey(number),
                leading: CircleAvatar(child: Text('$number')),
                title: Text('Tin số $number'),
              );
            },
          ),
          SliverPadding(
              padding: EdgeInsets.only(bottom: 88 + MediaQuery.paddingOf(context).bottom)),
        ],
      ),
    );
  }
}
