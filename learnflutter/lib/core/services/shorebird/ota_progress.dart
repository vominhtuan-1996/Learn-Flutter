import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'shorebird_service.dart';

const otaGradient = LinearGradient(
  colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

/// Title, percentage and slider of a patch download, used by the update card
/// and the splash screen.
class OtaProgress extends StatefulWidget {
  const OtaProgress({
    super.key,
    required this.phase,
    required this.color,
    this.footer,
  });

  static const Duration finishDuration = Duration(milliseconds: 1200);

  final ValueListenable<OtaPhase> phase;
  final Color color;

  /// Shown once the bar reaches 100%.
  final Widget? footer;

  @override
  State<OtaProgress> createState() => _OtaProgressState();
}

class _OtaProgressState extends State<OtaProgress>
    with SingleTickerProviderStateMixin {
  // Shorebird reports no progress. The bar slows down towards this value and
  // only passes it once the patch is on disk.
  static const double _waitingLimit = 0.9;

  late final AnimationController _progress = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    widget.phase.addListener(_onPhase);
    _onPhase();
  }

  @override
  void dispose() {
    widget.phase.removeListener(_onPhase);
    _progress.dispose();
    super.dispose();
  }

  void _onPhase() {
    switch (widget.phase.value) {
      case OtaPhase.downloading:
        _progress.animateTo(_waitingLimit,
            duration: const Duration(seconds: 20), curve: Curves.easeOutCubic);
      case OtaPhase.ready:
        _progress.animateTo(1,
            duration: OtaProgress.finishDuration, curve: Curves.easeInOut);
      case OtaPhase.idle:
        _progress.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: widget.color, fontWeight: FontWeight.w600);
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final value = _progress.value;
        final done = value >= 1;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                      done
                          ? 'Bản cập nhật đã sẵn sàng'
                          : 'Đang tải bản cập nhật',
                      style: style),
                ),
                Text('${(value * 100).floor()}%',
                    style: style.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ],
            ),
            const SizedBox(height: 12),
            _ProgressSlider(value: value, trackColor: widget.color),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: done && widget.footer != null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: widget.footer)
                  : const SizedBox(width: double.infinity),
            ),
          ],
        );
      },
    );
  }
}

/// Looks like a slider but only displays: there is nothing to drag.
class _ProgressSlider extends StatelessWidget {
  const _ProgressSlider({required this.value, required this.trackColor});

  static const double _thumb = 24;

  final double value;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _thumb,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final left = (constraints.maxWidth - _thumb) * value;
          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: trackColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                height: 8,
                width: left + _thumb / 2,
                decoration: BoxDecoration(
                  gradient: otaGradient,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Positioned(
                left: left,
                child: Container(
                  width: _thumb,
                  height: _thumb,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, gradient: otaGradient),
                  child: Icon(value >= 1 ? Icons.check : Icons.arrow_downward,
                      size: 14, color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
