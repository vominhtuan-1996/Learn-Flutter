import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/matix/demos/tag_sphere_demo.dart';
import 'package:learnflutter/features/matix/demos/tesseract_demo.dart';
import 'package:learnflutter/features/matix/matix_screen.dart';
import 'package:learnflutter/features/matix/matrix_advanced_screen.dart';
import 'package:learnflutter/features/matix/widgets/cube_3d.dart';
import 'package:learnflutter/features/matix/widgets/trackball.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3, Vector4;

void main() {
  Future<void> pump(WidgetTester tester, Widget screen, [Size size = const Size(390, 844)]) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: screen));
  }

  Finder face(int number) =>
      find.descendant(of: find.byType(Cube3D), matching: find.text('$number'));

  testWidgets('cube only shows faces turned to the viewer', (tester) async {
    Future<Set<int>> visible(Matrix4 transform) async {
      await tester.pumpWidget(MaterialApp(home: Cube3D(transform: transform)));
      return {
        for (var i = 1; i <= 6; i++)
          if (tester.any(face(i))) i,
      };
    }

    expect(await visible(Matrix4.identity()), {1});
    expect(await visible(Matrix4.rotationY(math.pi)), {6});
    final corner = Matrix4.rotationX(-0.6)..multiply(Matrix4.rotationY(0.7));
    expect(await visible(corner), hasLength(3));
  });

  testWidgets('dragging the cube moves its near side with the finger', (tester) async {
    await pump(tester, const MatrixScreen());
    final before = tester.getCenter(face(1));
    await tester.dragFrom(tester.getCenter(find.byType(Cube3D)), const Offset(50, 0));
    await tester.pump();
    expect(tester.getCenter(face(1)).dx, greaterThan(before.dx));
  });

  testWidgets('drags past half a turn stay within the sliders, reset restores', (tester) async {
    await pump(tester, const MatrixScreen());
    final before = tester.getCenter(face(1));
    for (var i = 0; i < 12; i++) {
      await tester.dragFrom(tester.getCenter(find.byType(Cube3D)), const Offset(90, 60));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byTooltip('Đặt lại'));
    await tester.pump();
    expect(tester.getCenter(face(1)), before);
  });

  testWidgets('fits a landscape phone', (tester) async {
    await pump(tester, const MatrixScreen(), const Size(844, 390));
    expect(tester.takeException(), isNull);
  });

  testWidgets('every advanced demo animates and can be dragged', (tester) async {
    await pump(tester, const MatrixAdvancedScreen());
    for (final title in ['Rubik', 'Khối 4D', 'Quả cầu chữ', 'Vòng quay', 'Gấp bản đồ']) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.flingFrom(const Offset(195, 330), const Offset(80, 10), 600);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull, reason: title);
    }
  });

  testWidgets('switching between untouched demos disposes them cleanly', (tester) async {
    await pump(tester, const MatrixAdvancedScreen());
    for (final title in ['Khối 4D', 'Quả cầu chữ', 'Vòng quay', 'Gấp bản đồ', 'Rubik']) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: title);
    }
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('swiping a sticker turns a layer and solving undoes it', (tester) async {
    await pump(tester, const MatrixAdvancedScreen());
    expect(find.text('Đã xong'), findsOneWidget);
    await tester.dragFrom(const Offset(195, 340), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(find.text('Giải'), findsOneWidget);
    await tester.tap(find.text('Giải'));
    await tester.pumpAndSettle();
    expect(find.text('Đã xong'), findsOneWidget);
  });

  test('trackball turns the near side along the drag', () {
    final near = Vector3(0, 0, -1);
    expect(Trackball.turn(const Offset(10, 0)).transformed3(near).x, greaterThan(0));
    expect(Trackball.turn(const Offset(0, 10)).transformed3(near).y, greaterThan(0));
  });

  test('4D rotation keeps lengths and mixes only its own plane', () {
    final turned = planeRotation(0, 3, 0.8).transformed(Vector4(1, 2, 3, 4));
    expect(turned.length, closeTo(Vector4(1, 2, 3, 4).length, 1e-9));
    expect(turned.y, 2);
    expect(turned.z, 3);
  });

  test('fibonacci points all lie on the sphere', () {
    for (final point in fibonacciSphere(32)) {
      expect(point.length, closeTo(1, 1e-9));
    }
  });
}
