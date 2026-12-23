import 'package:flutter/material.dart';
import 'package:learnflutter/features/loadmore/extension/pullup_loadmore_wrapper.dart';

/// Pull past the end of the list to load ten more, up to fifty.
class PullUpLoadMorePage extends StatefulWidget {
  const PullUpLoadMorePage({super.key});

  @override
  State<PullUpLoadMorePage> createState() => _PullUpLoadMorePageState();
}

class _PullUpLoadMorePageState extends State<PullUpLoadMorePage> {
  int _count = 20;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Kéo lên để tải thêm ($_count)')),
        body: PullUpLoadMoreWrapper(
          hasMore: _count < 50,
          onLoadMore: () async {
            await Future<void>.delayed(const Duration(seconds: 1));
            if (mounted) setState(() => _count += 10);
          },
          children: [for (var i = 1; i <= _count; i++) ListTile(title: Text('Dòng $i'))],
        ),
      );
}
