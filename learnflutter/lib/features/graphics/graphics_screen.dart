import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:learnflutter/features/graphics/drawing_controller.dart';
import 'package:learnflutter/features/graphics/stroke.dart';
import 'package:learnflutter/features/graphics/widgets/brush_picker.dart';
import 'package:learnflutter/features/graphics/widgets/drawing_canvas.dart';

const _colors = [
  Color(0xFF22D3EE),
  Color(0xFF3B82F6),
  Color(0xFFA855F7),
  Color(0xFFEC4899),
  Color(0xFFEF4444),
  Color(0xFFF97316),
  Color(0xFFFACC15),
  Color(0xFF22C55E),
  Color(0xFFFFFFFF),
  Color(0xFF1F2937),
];

enum _Action {
  replay('Tua lại từ đầu', Icons.play_circle_outline_rounded),
  paper('Đổi nền sáng, tối', Icons.contrast_rounded),
  save('Lưu ảnh', Icons.download_rounded);

  const _Action(this.title, this.icon);

  final String title;
  final IconData icon;
}

/// A drawing board with brushes that glow, burn, flow and grow.
class GraphicsScreen extends StatefulWidget {
  const GraphicsScreen({super.key});

  @override
  State<GraphicsScreen> createState() => _GraphicsScreenState();
}

class _GraphicsScreenState extends State<GraphicsScreen> {
  static const _night = Color(0xFF0B1020);
  static const _paper = Color(0xFFFDFBF5);

  final _controller = DrawingController();
  final _board = GlobalKey();
  bool _isPaper = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final board = _board.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    String result;
    try {
      final image = await board.toImage(pixelRatio: ratio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await Gal.putImageBytes(data!.buffer.asUint8List());
      result = 'Đã lưu vào thư viện ảnh';
    } on GalException catch (error) {
      result = error.type == GalExceptionType.accessDenied
          ? 'Chưa có quyền lưu ảnh. Hãy bật trong Cài đặt.'
          : 'Không lưu được ảnh';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(result)));
  }

  void _run(_Action action) {
    switch (action) {
      case _Action.replay:
        _controller.replay();
      case _Action.paper:
        setState(() => _isPaper = !_isPaper);
      case _Action.save:
        _save();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF111827),
        appBar: AppBar(
          title: const Text('Bảng vẽ'),
          backgroundColor: const Color(0xFF111827),
          foregroundColor: Colors.white,
          actions: [_buildHistory(), _buildSymmetry(), _buildMenu()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: RepaintBoundary(
                  key: _board,
                  child: ColoredBox(
                    color: _isPaper ? _paper : _night,
                    child: Stack(
                      children: [
                        _buildHint(),
                        DrawingCanvas(controller: _controller),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buildTools(),
              BrushPicker(
                selected: _controller.brush,
                color: _controller.color,
                onSelected: (brush) => setState(() => _controller.brush = brush),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      );

  Widget _buildHistory() => ListenableBuilder(
        listenable: _controller,
        builder: (_, __) => Row(
          children: [
            IconButton(
              tooltip: 'Hoàn tác',
              onPressed: _controller.canUndo ? _controller.undo : null,
              disabledColor: Colors.white30,
              icon: const Icon(Icons.undo_rounded),
            ),
            IconButton(
              tooltip: 'Làm lại',
              onPressed: _controller.canRedo ? _controller.redo : null,
              disabledColor: Colors.white30,
              icon: const Icon(Icons.redo_rounded),
            ),
            IconButton(
              tooltip: 'Xoá hết',
              onPressed: _controller.strokes.isEmpty
                  ? null
                  : () => _controller.clear(burst: !MediaQuery.disableAnimationsOf(context)),
              disabledColor: Colors.white30,
              icon: const Icon(Icons.auto_delete_rounded),
            ),
          ],
        ),
      );

  Widget _buildSymmetry() => PopupMenuButton(
        tooltip: 'Đối xứng',
        initialValue: _controller.symmetry,
        onSelected: (symmetry) => setState(() => _controller.symmetry = symmetry),
        icon: Icon(
          Icons.filter_vintage_rounded,
          color: _controller.symmetry == StrokeSymmetry.none ? null : const Color(0xFF22D3EE),
        ),
        itemBuilder: (_) => [
          for (final symmetry in StrokeSymmetry.values)
            PopupMenuItem(value: symmetry, child: Text(symmetry.title)),
        ],
      );

  Widget _buildMenu() => PopupMenuButton(
        onSelected: _run,
        itemBuilder: (_) => [
          for (final action in _Action.values)
            PopupMenuItem(
              value: action,
              child: Row(
                children: [Icon(action.icon), const SizedBox(width: 12), Text(action.title)],
              ),
            ),
        ],
      );

  Widget _buildHint() => Positioned.fill(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (_, __) => Visibility(
            visible: _controller.isEmpty && !_controller.isMoving,
            child: Center(
              child: Text(
                'Vẽ bằng một hoặc nhiều ngón tay',
                style: TextStyle(color: _isPaper ? Colors.black45 : Colors.white54, fontSize: 16),
              ),
            ),
          ),
        ),
      );

  Widget _buildTools() => Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                for (final (index, color) in _colors.indexed)
                  Semantics(
                    button: true,
                    label: 'Màu ${index + 1}',
                    selected: color == _controller.color,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _controller.color = color),
                      child: SizedBox.square(
                        dimension: 44,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: color == _controller.color ? 34 : 26,
                            height: color == _controller.color ? 34 : 26,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: color == _controller.color ? Colors.white : Colors.white24,
                                width: color == _controller.color ? 3 : 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              const SizedBox(width: 16),
              const Icon(Icons.line_weight_rounded, color: Colors.white70, size: 20),
              Expanded(
                child: Slider(
                  min: 3,
                  max: 26,
                  value: _controller.width,
                  label: 'Cỡ nét',
                  onChanged: (width) => setState(() => _controller.width = width),
                ),
              ),
            ],
          ),
        ],
      );
}
