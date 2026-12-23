import 'package:flutter/material.dart';
import 'package:learnflutter/features/loading/loading_kind.dart';
import 'package:learnflutter/features/loading/widgets/demo_post.dart';
import 'package:learnflutter/features/loading/widgets/effect_options.dart';
import 'package:learnflutter/features/loading/widgets/loop_builder.dart';
import 'package:learnflutter/features/loading/widgets/reveal.dart';
import 'package:learnflutter/features/loading/widgets/shimmer_effects.dart';

/// A skeleton in the light of [kind], which gives way to its content in a chosen way.
class ShimmerKindPage extends StatefulWidget {
  const ShimmerKindPage({super.key, required this.kind, this.reveal = RevealKind.circle});

  final ShimmerKind kind;

  /// The way that is chosen at first.
  final RevealKind reveal;

  @override
  State<ShimmerKindPage> createState() => _ShimmerKindPageState();
}

class _ShimmerKindPageState extends State<ShimmerKindPage> with SingleTickerProviderStateMixin {
  late final AnimationController _loaded;
  final _touch = ValueNotifier<Offset?>(null);
  final _options = EffectOptions();
  late RevealKind _reveal = widget.reveal;

  @override
  void initState() {
    super.initState();
    _loaded = AnimationController(vsync: this, duration: _options.reveal);
    _options.addListener(() => _loaded.duration = _options.reveal);
  }

  @override
  void dispose() {
    _loaded.dispose();
    _touch.dispose();
    _options.dispose();
    super.dispose();
  }

  void _toggle() {
    final isLoaded = _loaded.value > 0;
    setState(() {
      if (isLoaded) {
        _loaded.value = 0;
      } else if (MediaQuery.disableAnimationsOf(context)) {
        _loaded.value = 1;
      } else {
        _loaded.forward();
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.kind.title),
          actions: [EffectOptionsButton(options: _options, hasReveal: true)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(widget.kind.hint, textAlign: TextAlign.center),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Listener(
                    onPointerDown: (event) => _touch.value = event.localPosition,
                    onPointerMove: (event) => _touch.value = event.localPosition,
                    child: ListenableBuilder(
                      listenable: _options,
                      builder: (_, __) => LoopBuilder(
                        speed: _options.speed,
                        isPaused: _options.isPaused,
                        isReversed: _options.isReversed,
                        builder: (_, loop) => Reveal(
                          progress: _loaded,
                          shape: _reveal.shape,
                          origin: _touch.value,
                          skeleton: Semantics(
                            label: 'Đang tải',
                            child: Tinted(
                              tint: _options.tint,
                              child: EffectShimmer(
                                effect: widget.kind.effect,
                                loop: loop,
                                touch: _touch,
                                child: const DemoPost(isSkeleton: true),
                              ),
                            ),
                          ),
                          content: const DemoPost(isSkeleton: false),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final reveal in RevealKind.values)
                          ChoiceChip(
                            label: Text(reveal.title),
                            selected: reveal == _reveal,
                            onSelected: (_) => setState(() => _reveal = reveal),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _toggle,
                        child:
                            Text(_loaded.value > 0 || _loaded.isAnimating ? 'Tải lại' : 'Tải xong'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
