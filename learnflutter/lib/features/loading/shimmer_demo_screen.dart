import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/base_shimmer_builder.dart';
import 'package:learnflutter/shared/widgets/feedback/shimmer/widget/shimmer_box.dart';

/// The two ways to use the shared shimmer widgets, switching between loading and loaded.
class ShimmerDemoScreen extends StatefulWidget {
  const ShimmerDemoScreen({super.key});

  @override
  State<ShimmerDemoScreen> createState() => _ShimmerDemoScreenState();
}

class _ShimmerDemoScreenState extends State<ShimmerDemoScreen> {
  bool _isLoading = true;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Shimmer Demo')),
        body: ListView(
          padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
          children: [
            SwitchListTile(
              title: const Text('Đang tải'),
              value: _isLoading,
              onChanged: (value) => setState(() => _isLoading = value),
            ),
            const _Title('BaseShimmerList', 'Phủ ánh sáng lên chính widget thật'),
            BaseShimmerList(
              isLoading: _isLoading,
              child: Column(
                children: [
                  for (var i = 1; i <= 3; i++)
                    ListTile(
                      leading: CircleAvatar(child: Text('$i')),
                      title: Text('Bài viết $i'),
                      subtitle: const Text('Mô tả ngắn của bài viết'),
                    ),
                ],
              ),
            ),
            const _Title('BaseShimmerBuilder', 'Khung xương riêng, đổi sang nội dung khi tải xong'),
            BaseShimmerBuilder(
              isLoading: _isLoading,
              shimmerContent: const Column(
                children: [
                  ShimmerCard(),
                  ShimmerListTile(),
                  ShimmerListTile(hasAvatar: false, lineCount: 3),
                ],
              ),
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Card(
                  child: ListTile(
                    leading: Icon(Icons.check_circle_rounded),
                    title: Text('Đã tải xong'),
                    subtitle: Text('Nội dung thật thay cho khung xương'),
                  ),
                ),
              ),
            ),
            const _Title('ShimmerBox', 'Các mảnh để tự ghép khung xương'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: BaseShimmerBuilder(
                isLoading: true,
                shimmerContent: Row(
                  children: [
                    ShimmerBox.rect(width: 80, height: 80),
                    SizedBox(width: 12),
                    ShimmerBox.circle(size: 64),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerBox.line()),
                  ],
                ),
                child: SizedBox(),
              ),
            ),
          ],
        ),
      );
}

class _Title extends StatelessWidget {
  const _Title(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
}
