import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:learnflutter/features/map/map_3d_objects/map_objects_painter.dart';
import 'package:learnflutter/features/map/map_3d_objects/map_projection.dart';
import 'package:learnflutter/features/map/map_3d_objects/solid_model.dart';

/// 3D models that stand on Google Maps: they tilt, turn and scale along with it.
///
/// google_maps_flutter cannot do this, so they are drawn on top, with the camera of the map.
class Map3dObjectsScreen extends StatefulWidget {
  const Map3dObjectsScreen({super.key});

  @override
  State<Map3dObjectsScreen> createState() => _Map3dObjectsScreenState();
}

class _Map3dObjectsScreenState extends State<Map3dObjectsScreen> {
  static const _start = CameraPosition(
    target: LatLng(10.78265, 106.69590), // Hồ Con Rùa
    zoom: 18.5,
    tilt: 60,
    bearing: 30,
  );
  static const _kinds = [
    ('Nhà nhỏ', 'assets/3d/house/house.glb', 3.0),
    ('Nhà chi tiết', 'assets/3d/house/house_detailed.glb', 3.0),
    ('Đồi núi', 'assets/3d/house/house_scene.glb', 1.0),
  ];

  final _camera = ValueNotifier(_start);
  final _objects = <MapObject>[];
  final _models = <String, Future<SolidModel>>{};
  GoogleMapController? _controller;
  Size _size = Size.zero;
  double? _eyeDistance;
  MapObject? _selected;
  int _kind = 1;

  @override
  void initState() {
    super.initState();
    _add(_start.target);
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  Future<void> _add(LatLng position) async {
    final (_, asset, scale) = _kinds[_kind];
    final SolidModel model;
    try {
      model = await (_models[asset] ??= SolidModel.load(asset));
    } catch (e) {
      _models.remove(asset);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không đọc được model: $e')));
      }
      return;
    }
    if (!mounted) return;
    setState(() => _objects.add(
          _selected = MapObject(model: model, position: position, scale: scale),
        ));
  }

  /// Asks the map where it draws one point, once: the answer holds for every camera position.
  Future<void> _measure() async {
    final controller = _controller;
    if (controller == null || _eyeDistance != null || _size.isEmpty) return;
    final camera = _camera.value;
    final view = MapProjection(camera, _size, 1);
    final pixelsAhead = _size.height / 2;
    final ratio = defaultTargetPlatform == TargetPlatform.android
        ? MediaQuery.devicePixelRatioOf(context)
        : 1.0; // iOS answers in points already.
    final point = await controller.getScreenCoordinate(view.ahead(pixelsAhead));
    if (!mounted || camera != _camera.value) return; // Moved meanwhile; the next stop tries again.
    final distance = view.solveEyeDistance(
      pixelsAhead: pixelsAhead,
      pixelsAbove: _size.height / 2 - point.y / ratio,
    );
    // A map that is not laid out yet answers nonsense, and reports nothing when it is.
    final isPlausible = distance != null && distance > _size.height / 2 && distance < _size.height * 8;
    if (isPlausible) {
      setState(() => _eyeDistance = distance);
    } else if (camera.tilt >= 20) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (mounted) await _measure();
    }
  }

  /// The map only tells the ground behind the finger; a model rises above its own ground.
  void _select(LatLng ground) {
    final eyeDistance = _eyeDistance;
    if (eyeDistance == null) return;
    final view = MapProjection(_camera.value, _size, eyeDistance);
    final offset = view.groundOffset(ground);
    final finger = view.project(offset.dx, offset.dy, 0);
    setState(() => _selected = finger == null
        ? null
        : _objects.reversed
            .where((object) => object.boundsIn(view)?.contains(finger) ?? false)
            .firstOrNull);
  }

  void _toggleTilt() {
    final now = _camera.value;
    _controller?.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
      target: now.target,
      zoom: now.zoom,
      bearing: now.bearing,
      tilt: now.tilt > 10 ? 0 : 60,
    )));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Vật thể 3D trên bản đồ'),
          actions: [
            IconButton(
              tooltip: 'Nghiêng / nhìn thẳng xuống',
              onPressed: _toggleTilt,
              icon: const Icon(Icons.threed_rotation),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: LayoutBuilder(builder: (context, constraints) {
                _size = constraints.biggest;
                return Stack(
                  children: [
                    GoogleMap(
                      initialCameraPosition: _start,
                      buildingsEnabled: false, // The models would cover those in front of them.
                      zoomControlsEnabled: false, // Same.
                      onMapCreated: (controller) {
                        _controller = controller;
                        _measure();
                      },
                      onCameraMove: (position) => _camera.value = position,
                      onCameraIdle: _measure,
                      onTap: _select,
                      onLongPress: _add,
                    ),
                    if (_eyeDistance case final eyeDistance?)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: MapObjectsPainter(
                                camera: _camera,
                                objects: _objects,
                                eyeDistance: eyeDistance,
                                selected: _selected,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ),
            SafeArea(top: false, child: _panel()),
          ],
        ),
      );

  Widget _panel() {
    final selected = _selected;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Giữ lên bản đồ để đặt, chạm vào vật thể để chọn'),
          Wrap(
            spacing: 8,
            children: [
              for (final (i, (name, _, _)) in _kinds.indexed)
                ChoiceChip(
                  label: Text(name),
                  selected: i == _kind,
                  selectedColor: Theme.of(context).colorScheme.primary,
                  onSelected: (_) => setState(() => _kind = i),
                ),
            ],
          ),
          // Keeps its height, so that the map does not jump when the selection changes.
          Visibility(
            visible: selected != null,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Row(
              children: [
                const Icon(Icons.rotate_right, semanticLabel: 'Xoay'),
                Expanded(
                  child: Slider(
                    max: 360,
                    value: selected?.heading ?? 0,
                    onChanged: (value) => setState(() => _selected?.heading = value),
                  ),
                ),
                const Icon(Icons.zoom_out_map, semanticLabel: 'Kích thước'),
                Expanded(
                  child: Slider(
                    min: 0.5,
                    max: 10,
                    value: selected?.scale ?? 1,
                    onChanged: (value) => setState(() => _selected?.scale = value),
                  ),
                ),
                IconButton(
                  tooltip: 'Xoá',
                  onPressed: () => setState(() {
                    _objects.remove(_selected);
                    _selected = null;
                  }),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
