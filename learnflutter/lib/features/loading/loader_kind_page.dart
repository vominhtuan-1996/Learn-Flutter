import 'package:flutter/material.dart';
import 'package:learnflutter/features/loading/loading_kind.dart';
import 'package:learnflutter/features/loading/widgets/effect_options.dart';
import 'package:learnflutter/features/loading/widgets/loader_paints.dart';
import 'package:learnflutter/features/loading/widgets/loop_builder.dart';

/// One loader at full size, with a slider if it shows progress.
class LoaderKindPage extends StatefulWidget {
  const LoaderKindPage({super.key, required this.title, required this.paint, this.hasProgress = false});

  LoaderKindPage.of(LoaderKind kind, {Key? key})
      : this(key: key, title: kind.title, paint: kind.paint, hasProgress: kind.hasProgress);

  final String title;
  final LoaderPaint paint;
  final bool hasProgress;

  @override
  State<LoaderKindPage> createState() => _LoaderKindPageState();
}

class _LoaderKindPageState extends State<LoaderKindPage> with SingleTickerProviderStateMixin {
  late final AnimationController _value;
  final _options = EffectOptions();

  @override
  void initState() {
    super.initState();
    _value = AnimationController(vsync: this, duration: const Duration(seconds: 5));
    if (widget.hasProgress) _value.forward();
  }

  @override
  void dispose() {
    _value.dispose();
    _options.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          actions: [EffectOptionsButton(options: _options, hasScale: true)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360, maxHeight: 360),
                      child: ListenableBuilder(
                        listenable: _options,
                        builder: (_, __) => FractionallySizedBox(
                          widthFactor: _options.scale,
                          heightFactor: _options.scale,
                          child: LoopBuilder(
                            speed: _options.speed,
                            isPaused: _options.isPaused,
                            isReversed: _options.isReversed,
                            builder: (_, loop) => Semantics(
                              label: 'Đang tải',
                              child: Tinted(
                                tint: _options.tint,
                                child: LoaderView(paint: widget.paint, loop: loop, value: _value),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.hasProgress)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: AnimatedBuilder(
                          animation: _value,
                          builder: (_, __) => Slider(
                            value: _value.value,
                            onChanged: (value) => _value.value = value,
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Chạy lại',
                        onPressed: () => _value.forward(from: 0),
                        icon: const Icon(Icons.replay_rounded),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
}
