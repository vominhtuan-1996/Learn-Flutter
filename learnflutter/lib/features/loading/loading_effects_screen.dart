import 'package:flutter/material.dart';
import 'package:learnflutter/features/loading/loader_kind_page.dart';
import 'package:learnflutter/features/loading/loading_kind.dart';
import 'package:learnflutter/features/loading/shimmer_kind_page.dart';
import 'package:learnflutter/features/loading/widgets/loader_paints.dart';
import 'package:learnflutter/features/loading/widgets/loop_builder.dart';
import 'package:learnflutter/features/loading/widgets/reveal.dart';
import 'package:learnflutter/features/loading/widgets/shimmer_effects.dart';
import 'package:learnflutter/shared/widgets/feedback/liquid_loading_dialog.dart';

/// Every shimmer and loader, all running.
class LoadingEffectsScreen extends StatelessWidget {
  const LoadingEffectsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Hiệu ứng loading')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _demoDialog(context),
          icon: const Icon(Icons.water_drop_outlined),
          label: const Text('Thử dialog loading'),
        ),
        body: LoopBuilder(
          builder: (context, loop) => CustomScrollView(
            slivers: [
              const _Title('Shimmer'),
              _Grid(
                tiles: [
                  for (final kind in ShimmerKind.values)
                    _Tile(
                      title: kind.title,
                      page: ShimmerKindPage(kind: kind),
                      preview: EffectShimmer(
                        effect: kind.effect,
                        loop: loop,
                        child: const _TinySkeleton(),
                      ),
                    ),
                ],
              ),
              const _Title('Hiện nội dung'),
              _Grid(
                tiles: [
                  for (final kind in RevealKind.values)
                    _Tile(
                      title: kind.title,
                      page: ShimmerKindPage(kind: ShimmerKind.aurora, reveal: kind),
                      preview: Reveal(
                        // Waits a moment before and after.
                        progress: CurveTween(curve: const Interval(0.25, 0.75)).animate(loop),
                        shape: kind.shape,
                        skeleton: EffectShimmer(
                          effect: sweepShimmer,
                          loop: loop,
                          child: const _TinySkeleton(),
                        ),
                        content: const _TinySkeleton(isLoaded: true),
                      ),
                    ),
                ],
              ),
              for (final (title, hasProgress, advanced) in const [
                ('Vòng chờ', false, false),
                ('Có phần trăm', true, false),
                ('Nâng cao · 3D, hạt, sóng', false, true),
                ('Nâng cao · có phần trăm', true, true),
              ]) ...[
                _Title(title),
                _Grid(
                  tiles: [
                    for (final kind in LoaderKind.values)
                      if (kind.hasProgress == hasProgress && kind.isAdvanced == advanced)
                        _Tile(
                          title: kind.title,
                          page: LoaderKindPage.of(kind),
                          preview: LoaderView(paint: kind.paint, loop: loop),
                        ),
                  ],
                ),
              ],
              const _Title('Siêu nâng cao · GPU shader'),
              _Grid(
                tiles: [
                  for (final kind in GpuLoaderKind.values)
                    _Tile(
                      title: kind.title,
                      page: LoaderKindPage(title: kind.title, paint: kind.paint, hasProgress: kind.hasProgress),
                      preview: LoaderView(paint: kind.paint, loop: loop),
                    ),
                ],
              ),
              SliverPadding(
                padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
              ),
            ],
          ),
        ),
      );
}

/// Mô phỏng một tác vụ 3 bước để xem dialog giọt lỏng: đổi lời nhắn giữa chừng, bấm Huỷ để dừng.
Future<void> _demoDialog(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  var cancelled = false;
  final handle = LiquidLoadingDialog.show(context, message: 'Đang kết nối…', onCancel: () => cancelled = true);
  for (final step in ['Đang tải dữ liệu…', 'Sắp xong…']) {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!handle.isOpen) break;
    handle.message.value = step;
  }
  await Future<void>.delayed(const Duration(milliseconds: 1400));
  handle.close();
  messenger.showSnackBar(SnackBar(content: Text(cancelled ? 'Đã huỷ' : 'Tải xong')));
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        sliver: SliverToBoxAdapter(
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _Grid extends StatelessWidget {
  const _Grid({required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 200,
            mainAxisExtent: 176,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          delegate: SliverChildListDelegate(tiles),
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.page, required this.preview});

  final String title;
  final Widget page;
  final Widget preview;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Expanded(child: preview),
                const SizedBox(height: 10),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      );
}

class _TinySkeleton extends StatelessWidget {
  const _TinySkeleton({this.isLoaded = false});

  /// In color, as if the content had arrived.
  final bool isLoaded;

  @override
  Widget build(BuildContext context) {
    Widget bone({double? width, double? height, double radius = 5}) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: isLoaded ? Theme.of(context).colorScheme.primary : Colors.white,
            gradient: isLoaded && radius > 5
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFDBA74), Color(0xFFDB2777), Color(0xFF4338CA)],
                  )
                : null,
            borderRadius: BorderRadius.circular(radius),
          ),
        );
    return Column(
      children: [
        Row(
          children: [
            bone(width: 34, height: 34, radius: 17),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bone(height: 10),
                  const SizedBox(height: 6),
                  bone(width: 50, height: 10),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(child: bone(width: double.infinity, radius: 12)),
      ],
    );
  }
}
