import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnflutter/features/cinema_booking/cinema_3d_view.dart';
import 'package:learnflutter/features/cinema_booking/cinema_booking_screen.dart';
import 'package:learnflutter/features/cinema_booking/cinema_hall.dart';
import 'package:learnflutter/features/setting/cubit/setting_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

Seat _seat(String id) => hallSeats.firstWhere((s) => s.id == id);

void main() {
  group('hall geometry', () {
    test('seat ids are unique and the back row holds couple seats', () {
      expect(hallSeats.map((s) => s.id).toSet().length, hallSeats.length);
      final back = hallSeats.where((s) => s.row == Hall.coupleRow);
      expect(back.length, Hall.cols ~/ 2);
      expect(back.every((s) => s.type == SeatType.couple), isTrue);
    });

    test('mirrored seats have mirrored horizontal angles', () {
      final left = _seat('E1').view, right = _seat('E14').view;
      expect(left.horizontalAngle, closeTo(-right.horizontalAngle, 1e-9));
      expect(left.fieldOfView, closeTo(right.fieldOfView, 1e-9));
      expect(left.horizontalAngle, lessThan(0));
    });

    test('front row fills more of the view and needs more neck tilt', () {
      final front = _seat('A7').view, back = _seat('I7').view;
      expect(front.fieldOfView, greaterThan(back.fieldOfView));
      expect(front.verticalAngle, greaterThan(back.verticalAngle));
      expect(front.fieldOfView, greaterThan(70));
      expect(front.notes.first, startsWith('Quá gần'));
    });

    test('central back-middle seat scores higher than a front corner', () {
      expect(_seat('H7').view.score, greaterThan(_seat('A1').view.score));
      for (final s in hallSeats) {
        expect(s.view.score, inInclusiveRange(0, 100));
      }
    });

    test('bestFreeSeat skips taken seats', () {
      final best = bestFreeSeat({})!;
      final next = bestFreeSeat({best})!;
      expect(next, isNot(best));
      expect(next.view.score, lessThanOrEqualTo(best.view.score));
    });
  });

  group('CinemaBookingScreen', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      GoogleFonts.config.allowRuntimeFetching = false;
    });

    Future<CinemaBookingScreenState> pumpScreen(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(BlocProvider(
        create: (_) => SettingThemeCubit(),
        child: const MaterialApp(home: CinemaBookingScreen()),
      ));
      return tester.state(find.byType(CinemaBookingScreen));
    }

    Seat firstFree(CinemaBookingScreenState state, {int row = 6}) {
      final booked = bookedSeatsFor(3);
      return hallSeats.firstWhere((s) => s.row == row && !booked.contains(s));
    }

    testWidgets('should show the view report when a free seat is tapped',
        (tester) async {
      final state = await pumpScreen(tester);
      final seat = firstFree(state);

      await tester.tap(find.byKey(ValueKey('seat-${seat.id}')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.selected, [seat]);
      expect(state.viewing, seat);
      expect(find.text('Góc nhìn ghế ${seat.id}'), findsOneWidget);
      expect(find.text('•  ${seat.view.notes.first}'), findsOneWidget);
      expect(find.text('Đặt 1 vé'), findsOneWidget);
    });

    testWidgets('should ignore taps on sold seats', (tester) async {
      final state = await pumpScreen(tester);
      final sold = bookedSeatsFor(3).first;

      await tester.tap(find.byKey(ValueKey('seat-${sold.id}')));
      await tester.pump();

      expect(state.selected, isEmpty);
    });

    testWidgets('should close the 3D view and keep the seat selected',
        (tester) async {
      final state = await pumpScreen(tester);
      final seat = firstFree(state);

      await tester.tap(find.byKey(ValueKey('seat-${seat.id}')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('Về sơ đồ ghế'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(); // let the fade-out finish removing the overlay

      expect(state.viewing, isNull);
      expect(state.selected, [seat]);
      expect(find.text('Đặt vé xem phim'), findsOneWidget);

      // Tapping it again on the map deselects without reopening 3D.
      await tester.tap(find.byKey(ValueKey('seat-${seat.id}')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(state.selected, isEmpty);
      expect(state.viewing, isNull);
    });

    testWidgets('should fly the camera and allow looking around',
        (tester) async {
      await pumpScreen(tester);
      final seat = firstFree(tester.state(find.byType(CinemaBookingScreen)));
      await tester.tap(find.byKey(ValueKey('seat-${seat.id}')));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.drag(find.byType(Cinema3DView), const Offset(-120, 40));
      await tester.pump();
      await tester.tap(find.byType(Cinema3DView));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(Cinema3DView));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('should suggest the best free seat', (tester) async {
      final state = await pumpScreen(tester);

      await tester.tap(find.text('Chọn giúp ghế đẹp'));
      await tester.pump();

      expect(state.selected, [bestFreeSeat(bookedSeatsFor(3))]);
    });

    testWidgets('should book selected seats and mark them sold',
        (tester) async {
      final state = await pumpScreen(tester);
      final seat = firstFree(state);

      await tester.tap(find.byKey(ValueKey('seat-${seat.id}')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Đặt 1 vé'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('Đặt vé thành công'), findsOneWidget);
      expect(state.selected, isEmpty);

      await tester.tap(find.text('Xong'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.tap(find.byKey(ValueKey('seat-${seat.id}')));
      await tester.pump();
      expect(state.selected, isEmpty); // now sold
    });
  });
}
