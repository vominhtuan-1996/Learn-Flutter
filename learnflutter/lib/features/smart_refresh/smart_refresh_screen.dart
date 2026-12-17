import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/base_shimmer_builder.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/shimmer_box.dart';
import 'package:learnflutter/shared/widgets/lists/smart_refresh/pull_to_refresh.dart';

enum _HeaderStyle {
  classic('Cổ điển'),
  waterDrop('Giọt nước'),
  material('Material'),
  bezier('Bezier');

  const _HeaderStyle(this.label);

  final String label;
}

enum _Outcome {
  success('Thành công'),
  error('Lỗi');

  const _Outcome(this.label);

  final String label;
}

class SmartRefreshScreen extends StatefulWidget {
  const SmartRefreshScreen({super.key});

  @override
  State<SmartRefreshScreen> createState() => _SmartRefreshScreenState();
}

class _SmartRefreshScreenState extends State<SmartRefreshScreen> {
  static const int _pageSize = 12;
  static const int _lastPage = 3;
  static const _latency = Duration(milliseconds: 1000);

  var _controller = RefreshController();
  var _style = _HeaderStyle.classic;
  var _outcome = _Outcome.success;

  /// 0 until the first page has arrived.
  int _page = 0;

  /// Grows with each refresh, so a successful one visibly changes the list.
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Stands in for a request. Returns whether it worked.
  Future<bool> _request() async {
    final isSuccess = _outcome == _Outcome.success;
    await Future<void>.delayed(_latency);
    return isSuccess;
  }

  Future<void> _loadFirstPage() async {
    await Future<void>.delayed(_latency);
    if (mounted) _showFirstPage();
  }

  void _showFirstPage() => setState(() {
        _page = 1;
        _version++;
      });

  Future<void> _onRefresh() async {
    final controller = _controller;
    final isSuccess = await _request();
    // The header was swapped, or the screen closed, in the meantime.
    if (!mounted || controller != _controller) return;
    if (!isSuccess) {
      controller.refreshFailed();
      return;
    }
    _showFirstPage();
    controller.refreshCompleted(resetFooterState: true);
  }

  Future<void> _onLoading() async {
    final controller = _controller;
    final isSuccess = await _request();
    if (!mounted || controller != _controller) return;
    if (!isSuccess) {
      controller.loadFailed();
      return;
    }
    setState(() => _page++);
    _page < _lastPage ? controller.loadComplete() : controller.loadNoData();
  }

  /// A controller belongs to one SmartRefresher, so a new header gets a new one.
  void _selectStyle(_HeaderStyle style) {
    if (style == _style) return;
    final old = _controller;
    setState(() {
      _style = style;
      _controller = RefreshController(
        initialLoadStatus: _page == _lastPage ? LoadStatus.noMore : LoadStatus.idle,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  Widget _buildHeader(ColorScheme colors) => switch (_style) {
        _HeaderStyle.classic => const ClassicHeader(
            idleText: 'Kéo xuống để làm mới',
            releaseText: 'Thả ra để làm mới',
            refreshingText: 'Đang làm mới...',
            completeText: 'Đã làm mới',
            failedText: 'Làm mới thất bại',
          ),
        _HeaderStyle.waterDrop => WaterDropHeader(
            waterDropColor: colors.primary,
            complete: const _HeaderResult(Icons.check_rounded, 'Đã làm mới'),
            failed: const _HeaderResult(Icons.close_rounded, 'Làm mới thất bại'),
          ),
        _HeaderStyle.material =>
          MaterialClassicHeader(color: colors.primary, backgroundColor: colors.surface),
        _HeaderStyle.bezier => BezierCircleHeader(bezierColor: colors.primary),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Refresh Control')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                for (final style in _HeaderStyle.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(style.label),
                      selected: style == _style,
                      onSelected: (_) => _selectStyle(style),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                const Expanded(child: Text('Kết quả lần tới')),
                SegmentedButton<_Outcome>(
                  showSelectedIcon: false,
                  segments: [
                    for (final outcome in _Outcome.values)
                      ButtonSegment(value: outcome, label: Text(outcome.label)),
                  ],
                  selected: {_outcome},
                  onSelectionChanged: (selection) => setState(() => _outcome = selection.first),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: BaseShimmerBuilder(
              isLoading: _page == 0,
              shimmerContent: ListView(
                physics: const NeverScrollableScrollPhysics(),
                children: [for (var i = 0; i < _pageSize; i++) const ShimmerListTile()],
              ),
              child: _buildList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() => SmartRefresher(
        key: ValueKey(_style),
        controller: _controller,
        enablePullUp: true,
        header: _buildHeader(Theme.of(context).colorScheme),
        footer: const ClassicFooter(
          idleText: 'Kéo lên để tải thêm',
          canLoadingText: 'Thả ra để tải thêm',
          loadingText: 'Đang tải...',
          noDataText: 'Đã hết dữ liệu',
          failedText: 'Tải lỗi, chạm để thử lại',
        ),
        onRefresh: _onRefresh,
        onLoading: _onLoading,
        child: ListView.builder(
          itemCount: _page * _pageSize,
          itemBuilder: (_, index) => ListTile(
            leading: CircleAvatar(child: Text('${index + 1}')),
            title: Text('Mục ${index + 1}'),
            subtitle: Text('Bản cập nhật thứ $_version'),
          ),
        ),
      );
}

class _HeaderResult extends StatelessWidget {
  const _HeaderResult(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [Icon(icon, size: 20), const SizedBox(width: 8), Text(text)],
      );
}
