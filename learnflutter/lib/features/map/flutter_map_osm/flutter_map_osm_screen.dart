// ignore_for_file: prefer_const_constructors

import 'dart:async';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// [MapTileStyle] định nghĩa các loại tile style có thể dùng với CARTO Basemaps.
/// CARTO cung cấp tile miễn phí, không cần API key, giao diện đẹp tương tự Mapbox.
enum MapTileStyle {
  voyager,
  dark,
  light,
  satellite,
}

extension MapTileStyleExtension on MapTileStyle {
  String get label {
    switch (this) {
      case MapTileStyle.voyager:
        return 'Voyager';
      case MapTileStyle.dark:
        return 'Dark';
      case MapTileStyle.light:
        return 'Light';
      case MapTileStyle.satellite:
        return 'Satellite';
    }
  }

  IconData get icon {
    switch (this) {
      case MapTileStyle.voyager:
        return Icons.map_outlined;
      case MapTileStyle.dark:
        return Icons.dark_mode_outlined;
      case MapTileStyle.light:
        return Icons.light_mode_outlined;
      case MapTileStyle.satellite:
        return Icons.satellite_alt_outlined;
    }
  }

  /// [urlTemplate] trả về URL tile tương ứng với style.
  /// CARTO Basemaps: miễn phí, không cần API key, chất lượng cao.
  /// Satellite dùng OpenStreetMap (không có satellite thực từ CARTO free).
  String get urlTemplate {
    switch (this) {
      case MapTileStyle.voyager:
        // Giống Mapbox Streets — màu sắc tươi sáng, dễ đọc
        return 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';
      case MapTileStyle.dark:
        // Dark mode đẹp — phù hợp ứng dụng ban đêm
        return 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png';
      case MapTileStyle.light:
        // Light sạch sẽ — phù hợp ứng dụng ban ngày
        return 'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png';
      case MapTileStyle.satellite:
        // OpenStreetMap — fallback khi không có satellite miễn phí
        return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    }
  }
}

/// [FlutterMapOsmScreen] là màn hình bản đồ sử dụng flutter_map với CARTO Basemaps.
/// Marker A = vị trí realtime của máy (GPS local qua geolocator), marker B = điểm đích (tap bản đồ để đặt).
/// Tuyến đường A → B tự tính lại qua OSRM mỗi khi A di chuyển hoặc B đổi.
class FlutterMapOsmScreen extends StatefulWidget {
  const FlutterMapOsmScreen({super.key});

  @override
  State<FlutterMapOsmScreen> createState() => _FlutterMapOsmScreenState();
}

class _FlutterMapOsmScreenState extends State<FlutterMapOsmScreen> {
  final MapController _mapController = MapController();
  final Dio _dio =
      Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
  static const _distance = Distance();

  MapTileStyle _currentStyle = MapTileStyle.voyager;
  StreamSubscription<Position>? _positionSub;

  /// A: mặc định Hà Nội tới khi có GPS fix.
  LatLng _a = LatLng(21.0278, 105.8342);
  bool _hasGps = false;

  /// B: mặc định Hồ Hoàn Kiếm, tap bản đồ để đổi.
  LatLng _b = LatLng(21.0287, 105.8524);

  /// A lúc tính route gần nhất — để bỏ qua update GPS quá nhỏ.
  LatLng? _routedFrom;
  List<LatLng> _route = [];
  double? _routeMeters;
  double? _routeSeconds;
  bool _routing = false;
  int _routeRequestId = 0;

  @override
  void initState() {
    super.initState();
    _startLocation();
    _findRoute();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _dio.close(force: true);
    super.dispose();
  }

  Future<void> _startLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      _toast('GPS đang tắt — dùng vị trí mặc định');
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      _toast('Chưa cấp quyền vị trí — dùng vị trí mặc định');
      return;
    }
    if (!mounted) return;
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5),
    ).listen(_onPosition, onError: (e) => _toast('Lỗi GPS: $e'));
  }

  void _onPosition(Position p) {
    final first = !_hasGps;
    setState(() {
      _a = LatLng(p.latitude, p.longitude);
      _hasGps = true;
    });
    if (first) _fitBoth();
    // ponytail: chỉ gọi lại OSRM khi lệch >25m so với lần route trước, tránh spam server public.
    if (_routedFrom == null || _distance(_routedFrom!, _a) > 25) _findRoute();
  }

  Future<void> _findRoute() async {
    final id = ++_routeRequestId;
    final from = _a, to = _b;
    setState(() => _routing = true);
    try {
      // ponytail: OSRM demo server (free, không key, rate-limit). Production thì tự host OSRM/Valhalla.
      final res = await _dio.get(
        'https://router.project-osrm.org/route/v1/driving/'
        '${from.longitude},${from.latitude};${to.longitude},${to.latitude}',
        queryParameters: {'overview': 'full', 'geometries': 'geojson'},
      );
      if (id != _routeRequestId || !mounted) return; // đã có request mới hơn
      final route = (res.data['routes'] as List).first;
      final coords = route['geometry']['coordinates'] as List;
      setState(() {
        _route = coords.map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble())).toList();
        _routeMeters = (route['distance'] as num).toDouble();
        _routeSeconds = (route['duration'] as num).toDouble();
        _routedFrom = from;
      });
    } catch (e) {
      if (id != _routeRequestId || !mounted) return;
      // Fallback: đường thẳng khi offline / OSRM lỗi.
      setState(() {
        _route = [from, to];
        _routeMeters = _distance(from, to);
        _routeSeconds = null;
        _routedFrom = from;
      });
      _toast('Không tìm được đường, hiển thị đường thẳng');
    } finally {
      if (id == _routeRequestId && mounted) setState(() => _routing = false);
    }
  }

  void _fitBoth() {
    _mapController.fitCamera(
      CameraFit.coordinates(coordinates: [_a, _b], padding: const EdgeInsets.all(80), maxZoom: 16),
    );
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  String get _routeLabel {
    if (_routeMeters == null) return 'Đang tìm đường...';
    final km = (_routeMeters! / 1000).toStringAsFixed(_routeMeters! < 10000 ? 2 : 1);
    if (_routeSeconds == null) return '$km km (đường thẳng)';
    final min = (_routeSeconds! / 60).round();
    return '$km km · ${min >= 60 ? '${min ~/ 60}h ${min % 60}p' : '$min phút'}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chỉ đường A → B'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: 'Vị trí của tôi',
            onPressed: () => _mapController.move(_a, 16),
          ),
          IconButton(
            icon: const Icon(Icons.fit_screen),
            tooltip: 'Xem cả tuyến',
            onPressed: _fitBoth,
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCameraFit: CameraFit.coordinates(
                coordinates: [_a, _b],
                padding: const EdgeInsets.all(80),
                maxZoom: 16,
              ),
              minZoom: 3.0,
              maxZoom: 18.0,
              onTap: (_, point) {
                setState(() => _b = point);
                _findRoute();
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _currentStyle.urlTemplate,
                userAgentPackageName: 'com.example.learnflutter',
                maxZoom: 19,
              ),
              PolylineLayer(
                polylines: [
                  if (_route.length >= 2)
                    Polyline(
                      points: _route,
                      strokeWidth: 5,
                      color: Colors.blue.shade600,
                      borderStrokeWidth: 2,
                      borderColor: Colors.white,
                    ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _b,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: _MarkerPin(color: Colors.red, label: 'B'),
                  ),
                  Marker(
                    point: _a,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: _MarkerPin(color: _hasGps ? Colors.blue : Colors.grey, label: 'A'),
                  ),
                ],
              ),
            ],
          ),

          /// Thông tin tuyến — trên cùng.
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Icon(_hasGps ? Icons.gps_fixed : Icons.gps_off,
                        size: 18, color: _hasGps ? Colors.blue : Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_routeLabel, style: const TextStyle(fontWeight: FontWeight.w600))),
                    if (_routing)
                      const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    else
                      const Text('Tap để đặt B', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),

          /// Panel chọn style bản đồ — góc dưới bên phải.
          Positioned(
            bottom: 24,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: MapTileStyle.values.map((style) {
                final isSelected = _currentStyle == style;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _currentStyle = style),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      width: isSelected ? 108 : 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected ? Theme.of(context).colorScheme.primary : Colors.white.withOpacity(0.92),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(style.icon, size: 20, color: isSelected ? Colors.white : Colors.grey.shade700),
                          if (isSelected) ...[
                            const SizedBox(width: 6),
                            Text(
                              style.label,
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          /// Badge nguồn dữ liệu — góc dưới bên trái.
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.45),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${_currentStyle == MapTileStyle.satellite ? '© OpenStreetMap' : '© CARTO  © OpenStreetMap'}  · Route © OSRM',
                style: const TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [_MarkerPin] là widget pin đánh dấu tuỳ chỉnh với màu và nhãn chữ.
class _MarkerPin extends StatelessWidget {
  final Color color;
  final String label;

  const _MarkerPin({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.5),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        CustomPaint(
          size: const Size(10, 6),
          painter: _TrianglePainter(color: color),
        ),
      ],
    );
  }
}

/// [_TrianglePainter] vẽ mũi nhọn phía dưới của pin marker.
class _TrianglePainter extends CustomPainter {
  final Color color;
  const _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
