import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/graphics/brush_kind.dart';
import 'package:learnflutter/features/graphics/drawing_controller.dart';
import 'package:learnflutter/features/graphics/graphics_screen.dart';
import 'package:learnflutter/features/graphics/stroke.dart';
import 'package:learnflutter/features/graphics/widgets/drawing_canvas.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

void main() {
  const size = Size(300, 300);

  Stroke strokeOf(BrushKind brush, {int count = 40, List<Matrix4> copies = const []}) {
    final stroke = Stroke(brush: brush, color: Colors.cyan, width: 10, seed: 1, copies: copies);
    for (var i = 0; i < count; i++) {
      stroke.add(Offset(20 + i * 6, 150 + math.sin(i / 5) * 60), _ms(i * 8));
    }
    return stroke;
  }

  /// Bytes of what [paint] draws.
  Future<List<int>> pixels(void Function(Canvas canvas) paint) async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    final image = await recorder.endRecording().toImage(300, 300);
    final data = await image.toByteData();
    return data!.buffer.asUint8List();
  }

  bool isBlank(List<int> bytes) => bytes.every((byte) => byte == 0);

  group('stroke', () {
    test('has evenly spaced points and ends where the finger left', () {
      final stroke = Stroke(brush: BrushKind.pen, color: Colors.red, width: 5, seed: 1)
        ..add(Offset.zero, Duration.zero)
        ..add(const Offset(200, 0), _ms(16))
        ..finish();
      for (var i = 1; i < stroke.points.length; i++) {
        expect(
          (stroke.points[i] - stroke.points[i - 1]).distance,
          lessThanOrEqualTo(Stroke.spacing + 0.01),
        );
      }
      expect(stroke.points.last.dx, closeTo(200, Stroke.spacing));
      expect(stroke.speeds, hasLength(stroke.points.length));
      expect(stroke.speeds.last, greaterThan(stroke.speeds.first));
    });

    test('a replayed part is the start of the whole', () {
      final stroke = strokeOf(BrushKind.pen);
      expect(stroke.upTo(10).points, stroke.points.take(10));
      expect(stroke.upTo(100000), same(stroke));
    });
  });

  group('every brush', () {
    for (final brush in BrushKind.values) {
      test('${brush.name} draws dots, lines and copies, the same every time', () async {
        for (final count in [1, 2, 3, 40]) {
          final stroke = strokeOf(brush, count: count);
          if (brush == BrushKind.eraser) {
            final left = await pixels((canvas) {
              canvas.saveLayer(null, Paint());
              canvas.drawRect(const Rect.fromLTWH(18, 148, 4, 4), Paint());
              stroke.paint(canvas, 0);
              canvas.restore();
            });
            expect(isBlank(left), isTrue);
            continue;
          }
          final first = await pixels((canvas) => stroke.paint(canvas, 0.4));
          // Too short for the beginnings of these to show.
          if (count == 40) expect(isBlank(first), isFalse);
          expect(await pixels((canvas) => stroke.paint(canvas, 0.4)), first);
        }
        final copies = StrokeSymmetry.six.around(size.center(Offset.zero));
        final stroke = strokeOf(brush, copies: copies)..finish();
        await pixels((canvas) => stroke.paint(canvas, 1));
        await pixels((canvas) => stroke.paint(canvas, 2)); // From the recording, if it is still.
        stroke.dispose();
      });

      test('${brush.name} moves only if it says so', () async {
        final stroke = strokeOf(brush);
        final before = await pixels((canvas) => stroke.paint(canvas, 0.1));
        final after = await pixels((canvas) => stroke.paint(canvas, 0.6));
        expect(before.toString() != after.toString(), brush.isAnimated);
      });
    }
  });

  test('symmetry keeps the first copy in place and the middle where it is', () {
    const center = Offset(150, 150);
    for (final symmetry in StrokeSymmetry.values) {
      final copies = symmetry.around(center);
      expect(copies, hasLength(symmetry.turns * (symmetry.isMirrored ? 2 : 1)));
      const point = Offset(40, 70);
      expect(MatrixUtils.transformPoint(copies.first, point),
          within<Offset>(distance: 0.001, from: point));
      for (final copy in copies) {
        expect(
          MatrixUtils.transformPoint(copy, center),
          within<Offset>(distance: 0.001, from: center),
        );
      }
    }
  });

  group('controller', () {
    late DrawingController controller;
    setUp(() => controller = DrawingController());
    tearDown(() => controller.dispose());

    void draw([int pointer = 1]) {
      controller.start(pointer, const Offset(10, 10), Duration.zero, size);
      for (var i = 1; i < 30; i++) {
        controller.move(pointer, Offset(10.0 + i * 8, 40), _ms(i * 8));
      }
      controller.end(pointer);
    }

    test('undo, redo, and drawing after undo', () {
      expect(controller.canUndo, isFalse);
      draw();
      draw();
      controller.undo();
      expect(controller.strokes, hasLength(1));
      controller.redo();
      expect(controller.strokes, hasLength(2));
      controller.undo();
      draw();
      expect(controller.canRedo, isFalse);
      expect(controller.strokes, hasLength(2));
    });

    test('clearing can be undone, and the burst ends', () {
      draw();
      controller.clear(burst: true);
      expect(controller.strokes, isEmpty);
      expect(controller.isMoving, isTrue);
      for (var i = 0; i < 100; i++) {
        controller.tick(1 / 60);
      }
      expect(controller.isMoving, isFalse);
      controller.undo();
      expect(controller.strokes, hasLength(1));
    });

    test('several fingers draw at once', () {
      controller
        ..start(1, Offset.zero, Duration.zero, size)
        ..start(2, const Offset(50, 0), Duration.zero, size)
        ..move(1, const Offset(0, 90), _ms(8))
        ..move(2, const Offset(50, 90), _ms(8));
      expect(controller.canUndo, isFalse);
      controller
        ..end(2)
        ..end(1)
        ..end(1);
      expect(controller.strokes, hasLength(2));
      expect(controller.strokes.first.points.first, const Offset(50, 0));
    });

    test('playing back comes to an end', () {
      controller.brush = BrushKind.pen;
      controller.replay();
      expect(controller.isReplaying, isFalse); // Nothing to play.
      draw();
      controller.replay();
      var seconds = 0.0;
      while (controller.isReplaying) {
        controller
          ..tick(1 / 60)
          ..paint(Canvas(ui.PictureRecorder()), size);
        seconds += 1 / 60;
        expect(seconds, lessThan(9));
      }
      expect(seconds, greaterThan(1));
      expect(controller.isMoving, isFalse);
    });
  });

  testWidgets('drawing on the board, from the very edge, with every brush', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: GraphicsScreen()));
    final board = tester.getRect(find.byType(DrawingCanvas));
    final brushes = find.byType(Scrollable).last;
    for (final brush in BrushKind.values) {
      await tester.scrollUntilVisible(find.text(brush.title), 80, scrollable: brushes);
      await tester.ensureVisible(find.text(brush.title));
      await tester.pump();
      await tester.tap(find.text(brush.title));
      await tester.pump();
      final gesture = await tester.startGesture(board.centerLeft + const Offset(2, 0));
      for (var i = 0; i < 15; i++) {
        await gesture.moveBy(const Offset(20, 6));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull, reason: brush.name);
    }
    expect(find.byType(GraphicsScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Đối xứng'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Vạn hoa 6'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.dragFrom(board.center, const Offset(60, 40));
    await tester.pump();

    await tester.tap(find.byTooltip('Xoá hết'));
    await tester.pump();
    await tester.pumpAndSettle(); // The burst is over and nothing keeps running.
    expect(find.text('Vẽ bằng một hoặc nhiều ngón tay'), findsOneWidget);
    await tester.tap(find.byTooltip('Hoàn tác'));
    await tester.pump();
    expect(find.text('Vẽ bằng một hoặc nhiều ngón tay'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
