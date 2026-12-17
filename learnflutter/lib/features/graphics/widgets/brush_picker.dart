import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:learnflutter/features/graphics/brush_kind.dart';
import 'package:learnflutter/features/graphics/stroke.dart';

/// All brushes in a row, each with a small stroke of its own.
class BrushPicker extends StatelessWidget {
  const BrushPicker({
    super.key,
    required this.selected,
    required this.color,
    required this.onSelected,
  });

  final BrushKind selected;
  final Color color;
  final ValueChanged<BrushKind> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 78,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: BrushKind.values.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (_, index) {
            final brush = BrushKind.values[index];
            final isSelected = brush == selected;
            return Semantics(
              button: true,
              selected: isSelected,
              child: Material(
                color: isSelected ? Colors.white24 : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSelected(brush),
                  child: SizedBox(
                    width: 74,
                    child: Column(
                      children: [
                        Expanded(
                          child: brush == BrushKind.eraser
                              ? const Icon(Icons.auto_fix_normal_rounded, color: Colors.white)
                              : RepaintBoundary(
                                  child: CustomPaint(
                                    size: Size.infinite,
                                    painter: _SamplePainter(brush, color),
                                  ),
                                ),
                        ),
                        Text(
                          brush.title,
                          maxLines: 1,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
}

class _SamplePainter extends CustomPainter {
  const _SamplePainter(this.brush, this.color);

  final BrushKind brush;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Stroke(brush: brush, color: color, width: 4.5, seed: 4);
    for (var i = 0; i <= 24; i++) {
      stroke.add(
        Offset(
          size.width * (0.16 + 0.68 * i / 24),
          size.height / 2 + math.sin(i / 24 * math.pi * 2) * size.height * 0.2,
        ),
        Duration(milliseconds: i * 8),
      );
    }
    canvas.clipRect(Offset.zero & size);
    brush.paint(canvas, stroke, 0.4);
  }

  @override
  bool shouldRepaint(_SamplePainter old) => old.brush != brush || old.color != color;
}
