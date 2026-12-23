import 'package:flutter/material.dart';

/// How an effect is played. The page and its options sheet both listen to it.
class EffectOptions extends ChangeNotifier {
  double speed = 1;
  bool isPaused = false;
  bool isReversed = false;

  /// The effect in shades of one color. Null for its own colors.
  Color? tint;

  /// Part of the available space that a loader takes.
  double scale = 1;

  /// How long the content takes to appear.
  Duration reveal = const Duration(milliseconds: 1100);

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void reset() => update(() {
        speed = 1;
        isPaused = false;
        isReversed = false;
        tint = null;
        scale = 1;
        reveal = const Duration(milliseconds: 1100);
      });
}

/// Shows [child] in shades of [tint]: dark stays darker, light stays lighter, clear stays clear.
///
/// It filters the pixels, so it also works for effects with fixed colors and for shaders.
class Tinted extends StatelessWidget {
  const Tinted({super.key, required this.tint, required this.child});

  final Color? tint;
  final Widget child;

  static ColorFilter filterOf(Color tint) {
    const keep = 0.7; // Share of the tint; the rest is contrast.
    const contrast = 0.6;
    List<double> row(double channel) => [
          0.2126 * contrast, 0.7152 * contrast, 0.0722 * contrast, 0, //
          (channel * keep - contrast / 2 + 0.15) * 255,
        ];
    return ColorFilter.matrix([
      ...row(tint.r),
      ...row(tint.g),
      ...row(tint.b),
      0, 0, 0, 1, 0, //
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final tint = this.tint;
    return tint == null ? child : ColorFiltered(colorFilter: filterOf(tint), child: child);
  }
}

/// Opens the options sheet. [hasScale] and [hasReveal] add what only some pages have.
class EffectOptionsButton extends StatelessWidget {
  const EffectOptionsButton({
    super.key,
    required this.options,
    this.hasScale = false,
    this.hasReveal = false,
  });

  final EffectOptions options;
  final bool hasScale;
  final bool hasReveal;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Tuỳ chọn nâng cao',
        icon: const Icon(Icons.tune_rounded),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          // The effect stays in plain view while it is being tuned.
          barrierColor: Colors.transparent,
          builder: (_) => _OptionsSheet(options: options, hasScale: hasScale, hasReveal: hasReveal),
        ),
      );
}

class _OptionsSheet extends StatelessWidget {
  const _OptionsSheet({required this.options, required this.hasScale, required this.hasReveal});

  final EffectOptions options;
  final bool hasScale;
  final bool hasReveal;

  static const _tints = <(String, Color?)>[
    ('Gốc', null),
    ('Tím', Color(0xFF8B5CF6)),
    ('Xanh dương', Color(0xFF3B82F6)),
    ('Xanh ngọc', Color(0xFF14B8A6)),
    ('Cam', Color(0xFFF97316)),
    ('Hồng', Color(0xFFEC4899)),
  ];

  Widget _slider(String title, String shown, double value, double min, double max, int divisions,
          void Function(double) set) =>
      Row(
        children: [
          SizedBox(width: 84, child: Text(title)),
          Expanded(
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              label: shown,
              semanticFormatterCallback: (_) => '$title $shown',
              onChanged: (value) => options.update(() => set(value)),
            ),
          ),
          SizedBox(width: 48, child: Text(shown, textAlign: TextAlign.end)),
        ],
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ListenableBuilder(
            listenable: options,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child:
                          Text('Tuỳ chọn nâng cao', style: Theme.of(context).textTheme.titleMedium),
                    ),
                    TextButton(onPressed: options.reset, child: const Text('Đặt lại')),
                  ],
                ),
                _slider('Tốc độ', '${options.speed}x', options.speed, 0.25, 3, 11,
                    (value) => options.speed = value),
                if (hasScale)
                  _slider('Kích thước', '${(options.scale * 100).round()}%', options.scale, 0.2, 1,
                      8, (value) => options.scale = value),
                if (hasReveal)
                  _slider(
                      'Hiện trong',
                      '${(options.reveal.inMilliseconds / 1000).toStringAsFixed(1)}s',
                      options.reveal.inMilliseconds.toDouble(),
                      300,
                      3100,
                      14,
                      (value) => options.reveal = Duration(milliseconds: value.round())),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('Tạm dừng'),
                      selected: options.isPaused,
                      onSelected: (value) => options.update(() => options.isPaused = value),
                    ),
                    FilterChip(
                      label: const Text('Chạy ngược'),
                      selected: options.isReversed,
                      onSelected: (value) => options.update(() => options.isReversed = value),
                    ),
                    for (final (title, color) in _tints)
                      ChoiceChip(
                        avatar: color == null ? null : CircleAvatar(backgroundColor: color),
                        label: Text(title),
                        selected: options.tint == color,
                        onSelected: (_) => options.update(() => options.tint = color),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
