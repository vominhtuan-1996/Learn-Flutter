import 'package:flutter/material.dart';
import 'package:learnflutter/features/indicator/indicator_demo_page.dart';
import 'package:learnflutter/features/indicator/indicator_kind.dart';
import 'package:learnflutter/features/indicator/widgets/pull_indicator.dart';

/// Gallery of refresh indicators, each playing its whole cycle in a small preview.
class IndicatorExampleScreen extends StatefulWidget {
  const IndicatorExampleScreen({super.key});

  @override
  State<IndicatorExampleScreen> createState() => _IndicatorExampleScreenState();
}

class _IndicatorExampleScreenState extends State<IndicatorExampleScreen>
    with SingleTickerProviderStateMixin {
  /// Where a preview stands still when the system asks for less motion: just finished.
  static const double _restingPoint = 0.9;

  late final AnimationController _preview;

  @override
  void initState() {
    super.initState();
    _preview = AnimationController(vsync: this, duration: const Duration(seconds: 5));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _preview
        ..stop()
        ..value = _restingPoint;
    } else if (!_preview.isAnimating) {
      _preview.repeat();
    }
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Indicator')),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            for (final isAdvanced in const [false, true]) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    isAdvanced ? 'Nâng cao' : 'Cơ bản',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              _buildGrid(
                IndicatorKind.values.where((kind) => kind.isAdvanced == isAdvanced).toList(),
              ),
            ],
            const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(List<IndicatorKind> kinds) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisExtent: 150 + MediaQuery.textScalerOf(context).scale(60),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: kinds.length,
          itemBuilder: (_, index) => _IndicatorCard(kind: kinds[index], preview: _preview),
        ),
      );
}

class _IndicatorCard extends StatelessWidget {
  const _IndicatorCard({required this.kind, required this.preview});

  final IndicatorKind kind;
  final Animation<double> preview;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => IndicatorDemoPage(kind: kind)),
        ),
        child: Column(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedBuilder(
                        animation: preview,
                        builder: (context, _) =>
                            kind.visual(context, PullFrame.preview(preview.value)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                children: [
                  Text(
                    kind.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    kind.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
