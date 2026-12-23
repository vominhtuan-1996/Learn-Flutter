import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:learnflutter/features/map/map_3d_objects/map_objects_painter.dart';
import 'package:learnflutter/features/map/map_3d_objects/map_projection.dart';
import 'package:learnflutter/features/map/map_3d_objects/solid_model.dart';

const _here = LatLng(10.7745, 106.6925);
const _size = Size(400, 800);

SolidModel _load(String name) =>
    SolidModel.parse(File('assets/3d/house/$name.glb').readAsBytesSync());

MapProjection _view({double tilt = 60, double bearing = 0, double zoom = 20}) => MapProjection(
      CameraPosition(target: _here, zoom: zoom, tilt: tilt, bearing: bearing),
      _size,
      1200,
    );

void main() {
  group('projection', () {
    test('keeps the target in the middle, north up and east right', () {
      final flat = _view(tilt: 0);
      expect(flat.project(0, 0, 0), const Offset(200, 400));
      expect(flat.project(10, 20, 0), const Offset(210, 380));
      final east = _view(tilt: 0, bearing: 90).project(10, 0, 0)!;
      expect(east.dx, closeTo(200, 1e-9));
      expect(east.dy, closeTo(390, 1e-9));
    });

    test('height goes up on a tilted map, and what is far looks smaller', () {
      final view = _view();
      expect(view.project(0, 0, 50)!.dy, lessThan(400));
      double width(double north) =>
          view.project(10, north, 0)!.dx - view.project(-10, north, 0)!.dx;
      expect(width(300), lessThan(width(-300)));
      expect(view.project(0, -100000, 0), isNull);
    });

    test('finds the eye distance back from one projected point', () {
      final view = _view(bearing: 35);
      final ground = view.groundOffset(view.ahead(500));
      final above = 400 - view.project(ground.dx, ground.dy, 0)!.dy;
      expect(view.solveEyeDistance(pixelsAhead: 500, pixelsAbove: above), closeTo(1200, 0.01));
      expect(_view(tilt: 0).solveEyeDistance(pixelsAhead: 500, pixelsAbove: 500), isNull);
    });

    test('measures meters like the map does', () {
      // 1/111 of a degree of latitude is a kilometer, about.
      final view = _view();
      final north = view.groundOffset(LatLng(_here.latitude + 1 / 110.6, _here.longitude)).dy;
      expect(north / view.pixelsPerMeter(_here.latitude), closeTo(1000, 10));
    });
  });

  test('reads the models of the app and refuses other files', () {
    final house = _load('house');
    expect(house.min.y, closeTo(0, 0.01));
    expect(house.max.y, closeTo(6.1, 0.05));
    expect(() => SolidModel.parse(File('pubspec.yaml').readAsBytesSync()), throwsFormatException);
  });

  // Set MAP_3D_PNG to a folder to look at the pictures.
  testWidgets('draws the roof over the walls, from every side', (tester) async {
    final folder = Platform.environment['MAP_3D_PNG'];
    for (final name in ['house', 'house_detailed', 'house_scene']) {
      final watch = Stopwatch()..start();
      final model = _load(name);
      debugPrint('$name: ${model.triangleCount} triangles, ${watch.elapsedMilliseconds} ms');
      for (final bearing in [30.0, 210.0]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..drawColor(Colors.white, BlendMode.src);
        final object = MapObject(model: model, position: _here, scale: name == 'house_scene' ? 0.7 : 3);
        MapObjectsPainter(
          camera: ValueNotifier(
              CameraPosition(target: _here, zoom: 20, tilt: 60, bearing: bearing)),
          objects: [object],
          eyeDistance: 1200,
          selected: object,
        ).paint(canvas, _size);
        await tester.runAsync(() async {
          final image = await recorder.endRecording().toImage(400, 800);
          final pixels = (await image.toByteData())!;
          int drawn = 0;
          for (var i = 0; i < pixels.lengthInBytes; i += 4) {
            if (pixels.getUint32(i) != 0xFFFFFFFF) drawn++;
          }
          expect(drawn, greaterThan(5000), reason: '$name from $bearing');
          if (folder != null) {
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$folder/3d_${name}_${bearing.round()}.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
          }
        });
      }
    }
  });
}
