import 'package:flutter/material.dart';
import 'package:learnflutter/features/graphics/stroke.dart';
import 'package:learnflutter/features/graphics/widgets/brushes.dart';

enum BrushKind {
  pen('Bút mực', penBrush),
  marker('Dạ quang', markerBrush),
  eraser('Tẩy', eraserBrush),
  neon('Neon', neonBrush, isAnimated: true),
  rainbow('Cầu vồng', rainbowBrush, isAnimated: true),
  fire('Lửa', fireBrush, isAnimated: true),
  lightning('Tia sét', lightningBrush, isAnimated: true),
  glitter('Kim tuyến', glitterBrush, isAnimated: true),
  bubbles('Bong bóng', bubblesBrush, isAnimated: true),
  calligraphy('Thư pháp', calligraphyBrush),
  watercolor('Màu nước', watercolorBrush),
  spray('Phun sơn', sprayBrush),
  web('Tơ nhện', webBrush),
  tube('Ống 3D', tubeBrush),
  vine('Dây leo', vineBrush);

  const BrushKind(this.title, this.paint, {this.isAnimated = false});

  final String title;

  /// Draws a stroke that has at least one point. Time is in seconds.
  final void Function(Canvas canvas, Stroke stroke, double time) paint;

  /// Keeps moving after it has been drawn.
  final bool isAnimated;
}
