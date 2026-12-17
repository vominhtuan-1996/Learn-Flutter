import 'package:flutter/material.dart';
import 'package:learnflutter/features/indicator/indicator_kind.dart';
import 'package:learnflutter/features/indicator/widgets/pull_indicator.dart';

/// One list with the chosen indicator on it.
class IndicatorDemoPage extends StatefulWidget {
  const IndicatorDemoPage({super.key, required this.kind});

  final IndicatorKind kind;

  @override
  State<IndicatorDemoPage> createState() => _IndicatorDemoPageState();
}

class _IndicatorDemoPageState extends State<IndicatorDemoPage> {
  static const int _pageSize = 12;

  int _count = _pageSize;
  int _version = 1;

  bool get _loadsMore => widget.kind == IndicatorKind.fetchMore;

  /// Stands in for a request.
  Future<void> _load() async {
    await Future<void>.delayed(const Duration(milliseconds: 2400));
    if (!mounted) return;
    setState(() => _loadsMore ? _count += _pageSize : _version++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.kind.title)),
      body: SafeArea(
        child: PullIndicator(
          height: widget.kind.height,
          isTrailing: _loadsMore,
          visual: widget.kind.visual,
          onRefresh: _load,
          child: ListView.builder(
            itemCount: _count + 1,
            itemBuilder: (_, index) => index == 0
                ? ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: Text(
                      _loadsMore
                          ? 'Cuộn xuống cuối rồi kéo lên. Đang có $_count mục.'
                          : 'Kéo xuống để làm mới. Bản cập nhật thứ $_version.',
                    ),
                  )
                : ListTile(
                    leading: CircleAvatar(child: Text('$index')),
                    title: Text('Mục $index'),
                  ),
          ),
        ),
      ),
    );
  }
}
