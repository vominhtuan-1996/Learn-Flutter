import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Covers every line of text in [child] with a bar, so that a loading widget looks like a
/// skeleton instead of showing its placeholder words.
class TextBones extends SingleChildRenderObjectWidget {
  const TextBones({super.key, required Widget super.child});

  @override
  RenderTextBones createRenderObject(BuildContext context) => RenderTextBones();
}

class RenderTextBones extends RenderProxyBox {
  final _paint = Paint()..color = const Color(0xFFE2E5EA);

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    for (final bone in bones()) {
      context.canvas.drawRRect(bone.shift(offset), _paint);
    }
  }

  /// One bar for each line of text, where it is in this box.
  @visibleForTesting
  List<RRect> bones() {
    final bones = <RRect>[];
    void visit(RenderObject node) {
      if (node is RenderParagraph && node.hasSize) {
        final transform = node.getTransformTo(this);
        for (final line in _linesOf(node)) {
          // Starts a little below the top of the line, so that lines do not touch each other.
          final bar = MatrixUtils.transformRect(
            transform,
            Rect.fromLTRB(
              line.left,
              line.top + line.height * 0.08,
              line.right,
              line.bottom, // Down to the dots below Vietnamese letters.
            ),
          );
          bones.add(RRect.fromRectAndRadius(bar, Radius.circular(bar.height * 0.3)));
        }
      }
      node.visitChildren(visit);
    }

    visitChildren(visit);
    return bones;
  }

  static List<Rect> _linesOf(RenderParagraph paragraph) {
    final length = paragraph.text.toPlainText().length;
    final lines = <Rect>[];
    for (final box in paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: length),
    )) {
      final rect = box.toRect();
      if (rect.isEmpty) continue;
      // Differently styled parts of one line come as separate boxes.
      if (lines.isNotEmpty &&
          rect.center.dy < lines.last.bottom &&
          rect.center.dy > lines.last.top) {
        lines.last = lines.last.expandToInclude(rect);
      } else {
        lines.add(rect);
      }
    }
    return lines;
  }
}
