import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../cubit/rubik_solver_cubit.dart';
import '../domain/color_classifier.dart';
import '../domain/cube.dart';
import '../domain/face_extractor.dart';

/// Tỉ lệ cạnh khung hướng dẫn so với cạnh ngắn của khung hình.
const _guideFraction = 0.62;

const faceNames = {
  Face.U: 'TRÊN',
  Face.R: 'PHẢI',
  Face.F: 'TRƯỚC',
  Face.D: 'DƯỚI',
  Face.L: 'TRÁI',
  Face.B: 'SAU',
};

/// Quét một mặt: chụp ảnh -> OpenCV dò khung -> người dùng kéo 4 góc cho khớp mặt Rubik ->
/// nắn phối cảnh thành mặt phẳng vuông và lấy màu 9 ô.
class ScanView extends StatefulWidget {
  const ScanView({super.key, required this.step, required this.onCapture, required this.capturedCenters});
  final int step;
  final void Function(List<Lab> cells, Color center, Uint8List flatPng) onCapture;

  /// Lab + màu hiển thị của tâm các mặt đã quét, để đoán màu từng ô.
  final List<(Lab, Color)> capturedCenters;

  @override
  State<ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<ScanView> {
  CameraController? _controller;
  String? _error;
  bool _busy = false;
  PreparedPhoto? _photo;
  List<Offset>? _autoCorners;

  @override
  void initState() {
    super.initState();
    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      final cams = await availableCameras();
      final back = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.back, orElse: () => cams.first);
      final c = CameraController(back, ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _controller = c);
    } on CameraException catch (e) {
      setState(() => _error = 'Không mở được camera: ${e.description ?? e.code}');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _photo?.dispose();
    super.dispose();
  }

  Future<void> _shoot() async {
    final c = _controller;
    if (c == null || _busy) return;
    setState(() => _busy = true);
    try {
      HapticFeedback.mediumImpact();
      final file = await c.takePicture();
      final photo = preparePhoto(await file.readAsBytes());
      // ponytail: giải mã + dò khung chạy trên luồng UI (~100–200 ms với ảnh đã thu nhỏ); tách isolate nếu giật.
      final auto = detectFaceQuad(photo.mat);
      _photo?.dispose();
      setState(() {
        _photo = photo;
        _autoCorners = auto;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi chụp ảnh: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _retake() {
    _photo?.dispose();
    setState(() => _photo = null);
  }

  void _accept(FlatFace face) {
    HapticFeedback.mediumImpact();
    widget.onCapture([for (final c in face.cells) c.$1], face.cells[4].$2, face.png);
    _retake();
  }

  @override
  void didUpdateWidget(ScanView old) {
    super.didUpdateWidget(old);
    if (old.step != widget.step) _retake();
  }

  @override
  Widget build(BuildContext context) {
    final step = scanOrder[widget.step];
    final photo = _photo;
    return Column(
      children: [
        _Stepper(step: widget.step),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(children: [
            Text('Bước ${widget.step + 1}/6 · Mặt ${faceNames[step.face]}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              photo == null ? step.hint : 'Kéo 4 góc cho khung ôm sát mặt Rubik — lưới 3×3 phải trùng các ô màu.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ]),
        ),
        Expanded(
          child: photo == null
              ? _camera(faceNames[step.top]!)
              : _CropEditor(
                  key: ObjectKey(photo),
                  photo: photo,
                  initial: _autoCorners,
                  centers: widget.capturedCenters,
                  onRetake: _retake,
                  onAccept: _accept,
                ),
        ),
      ],
    );
  }

  Widget _camera(String topLabel) {
    final c = _controller;
    return Column(children: [
      Expanded(
        child: Center(
          child: _error != null
              ? Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center))
              : c == null || !c.value.isInitialized
                  ? const CircularProgressIndicator()
                  : AspectRatio(
                      aspectRatio: 1 / c.value.aspectRatio,
                      child: Stack(fit: StackFit.expand, children: [
                        CameraPreview(c),
                        CustomPaint(painter: _GuidePainter(topLabel)),
                        if (_busy)
                          const ColoredBox(color: Color(0x66000000), child: Center(child: CircularProgressIndicator())),
                      ]),
                    ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: c == null || _busy ? null : _shoot,
            icon: const Icon(Icons.camera_alt),
            label: const Text('Chụp'),
          ),
        ),
      ),
    ]);
  }
}

/// Khung vuông hướng dẫn + vùng tối bên ngoài.
class _GuidePainter extends CustomPainter {
  _GuidePainter(this.topLabel);
  final String topLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * _guideFraction;
    final rect = Rect.fromCenter(center: size.center(Offset.zero), width: side, height: side);
    canvas.drawPath(
      Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size),
          Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)))),
      Paint()..color = const Color(0x99000000),
    );
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 1.5;
    for (var i = 1; i < 3; i++) {
      canvas.drawLine(
          Offset(rect.left + rect.width * i / 3, rect.top), Offset(rect.left + rect.width * i / 3, rect.bottom), line);
      canvas.drawLine(
          Offset(rect.left, rect.top + rect.height * i / 3), Offset(rect.right, rect.top + rect.height * i / 3), line);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: 'Đặt mặt Rubik vừa khung · ▲ mặt $topLabel ở phía trên',
        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - 24);
    tp.paint(canvas, Offset(rect.center.dx - tp.width / 2, rect.top - tp.height - 10));
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.topLabel != topLabel;
}

/// Ảnh vừa chụp + 4 tay nắm góc. Mỗi lần thả tay nắm, nắn lại mặt phẳng để xem trước.
class _CropEditor extends StatefulWidget {
  const _CropEditor({
    super.key,
    required this.photo,
    required this.initial,
    required this.centers,
    required this.onRetake,
    required this.onAccept,
  });
  final PreparedPhoto photo;
  final List<Offset>? initial;
  final List<(Lab, Color)> centers;
  final VoidCallback onRetake;
  final ValueChanged<FlatFace> onAccept;

  @override
  State<_CropEditor> createState() => _CropEditorState();
}

class _CropEditorState extends State<_CropEditor> {
  late List<Offset> _corners = widget.initial ?? _defaultCorners();
  late FlatFace _flat = flattenFace(widget.photo.mat, _corners);
  int? _dragging;

  List<Offset> _defaultCorners() {
    final w = widget.photo.width.toDouble(), h = widget.photo.height.toDouble();
    final half = (w < h ? w : h) * _guideFraction / 2;
    final c = Offset(w / 2, h / 2);
    return [c + Offset(-half, -half), c + Offset(half, -half), c + Offset(half, half), c + Offset(-half, half)];
  }

  void _reflatten() => setState(() => _flat = flattenFace(widget.photo.mat, _corners));

  @override
  Widget build(BuildContext context) {
    final w = widget.photo.width.toDouble(), h = widget.photo.height.toDouble();
    return Column(children: [
      Expanded(
        child: LayoutBuilder(builder: (context, box) {
          // BoxFit.contain: đổi toạ độ ảnh <-> màn hình.
          final scale = (box.maxWidth / w) < (box.maxHeight / h) ? box.maxWidth / w : box.maxHeight / h;
          final offset = Offset((box.maxWidth - w * scale) / 2, (box.maxHeight - h * scale) / 2);
          Offset toScreen(Offset p) => offset + p * scale;
          return GestureDetector(
            onPanStart: (d) {
              // Chọn tay nắm gần ngón tay nhất (trong bán kính 48 px).
              var best = -1;
              var bestDist = 48.0;
              for (var i = 0; i < 4; i++) {
                final dist = (toScreen(_corners[i]) - d.localPosition).distance;
                if (dist < bestDist) {
                  best = i;
                  bestDist = dist;
                }
              }
              setState(() => _dragging = best < 0 ? null : best);
            },
            onPanUpdate: (d) {
              final i = _dragging;
              if (i == null) return;
              final p = _corners[i] + d.delta / scale;
              setState(() => _corners[i] = Offset(p.dx.clamp(0, w - 1), p.dy.clamp(0, h - 1)));
            },
            onPanEnd: (_) {
              if (_dragging != null) _reflatten();
              setState(() => _dragging = null);
            },
            child: Stack(children: [
              Positioned(
                left: offset.dx,
                top: offset.dy,
                width: w * scale,
                height: h * scale,
                child: Image.memory(widget.photo.displayJpg, fit: BoxFit.fill, gaplessPlayback: true),
              ),
              Positioned.fill(
                child: CustomPaint(painter: _QuadPainter([for (final c in _corners) toScreen(c)], _dragging)),
              ),
            ]),
          );
        }),
      ),
      _FlatPreview(flat: _flat, centers: widget.centers),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(children: [
          OutlinedButton.icon(
              onPressed: widget.onRetake, icon: const Icon(Icons.refresh), label: const Text('Chụp lại')),
          const SizedBox(width: 8),
          if (widget.initial != null)
            IconButton(
              tooltip: 'Dùng khung OpenCV dò được',
              onPressed: () {
                _corners = [...widget.initial!];
                _reflatten();
              },
              icon: const Icon(Icons.auto_fix_high),
            ),
          const Spacer(),
          FilledButton.icon(
            onPressed: () => widget.onAccept(_flat),
            icon: const Icon(Icons.check),
            label: const Text('Dùng mặt này'),
          ),
        ]),
      ),
    ]);
  }
}

class _QuadPainter extends CustomPainter {
  _QuadPainter(this.q, this.active);
  final List<Offset> q;
  final int? active;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()..addPolygon(q, true);
    canvas.drawPath(
      Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), outline),
      Paint()..color = const Color(0x80000000),
    );
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 1.5;
    for (var i = 1; i < 3; i++) {
      final t = i / 3;
      canvas.drawLine(quadPoint(q, t, 0), quadPoint(q, t, 1), grid);
      canvas.drawLine(quadPoint(q, 0, t), quadPoint(q, 1, t), grid);
    }
    canvas.drawPath(
      outline,
      Paint()
        ..color = const Color(0xFF22D3EE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(q[i], i == active ? 16 : 12, Paint()..color = const Color(0xFF22D3EE));
      canvas.drawCircle(q[i], i == active ? 6 : 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_QuadPainter old) => true;
}

/// Mặt phẳng đã nắn + 9 màu đọc được (viền = màu đoán theo tâm các mặt đã quét).
class _FlatPreview extends StatelessWidget {
  const _FlatPreview({required this.flat, required this.centers});
  final FlatFace flat;
  final List<(Lab, Color)> centers;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(flat.png, width: 96, height: 96, gaplessPlayback: true),
        ),
        const SizedBox(width: 12),
        const Icon(Icons.arrow_forward, size: 18),
        const SizedBox(width: 12),
        SizedBox(
          width: 96,
          height: 96,
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final (lab, color) in flat.cells)
                Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                    border: centers.isEmpty
                        ? null
                        : Border.all(color: centers[nearestCenter(lab, [for (final c in centers) c.$1])].$2, width: 3),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text('Mặt phẳng sau khi nắn phối cảnh (OpenCV) và màu 9 ô đọc được.',
              style: Theme.of(context).textTheme.bodySmall),
        ),
      ]),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(children: [
        for (var i = 0; i < 6; i++) ...[
          if (i > 0) Expanded(child: Container(height: 2, color: i <= step ? scheme.primary : scheme.outlineVariant)),
          CircleAvatar(
            radius: 14,
            backgroundColor:
                i < step ? scheme.primary : (i == step ? scheme.primaryContainer : scheme.surfaceContainerHighest),
            child: i < step
                ? Icon(Icons.check, size: 16, color: scheme.onPrimary)
                : Text(scanOrder[i].face.name,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: scheme.onSurface)),
          ),
        ],
      ]),
    );
  }
}
