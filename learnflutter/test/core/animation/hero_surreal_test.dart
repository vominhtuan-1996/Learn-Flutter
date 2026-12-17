import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_surreal_screen.dart';
import 'package:learnflutter/core/animation/hero_animation/warp_route.dart';

void main() {
  Future<void> start(WidgetTester tester, {bool loadsShaders = true}) async {
    tester.view.physicalSize = const Size(390, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HeroSurrealScreen()));
    if (loadsShaders) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    }
  }

  Future<void> fly(WidgetTester tester) async {
    for (var i = 0; i < 48; i++) {
      await tester.pump(const Duration(milliseconds: 32));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
  }

  Route<dynamic> routeOf(WidgetTester tester, String title) =>
      ModalRoute.of(tester.element(find.text(title)))!;

  final demos = {
    'Bên kia hố đen': (find.byType(Hero).first, WarpRoute),
    'Thứ còn lại sau lửa': (find.byIcon(Icons.local_fire_department_rounded), WarpRoute),
    'Dưới mặt nước': (find.byIcon(Icons.water_drop_rounded), WarpRoute),
    'Sau lớp kính': (find.byIcon(Icons.broken_image_rounded), WarpRoute),
    'Bụi đã lắng': (find.byIcon(Icons.blur_on_rounded), WarpRoute),
    'Trang kế tiếp': (find.byIcon(Icons.auto_stories_rounded), WarpRoute),
    'Đã tới nơi': (find.byIcon(Icons.rocket_launch_rounded), WarpRoute),
    'Ba điều ước': (find.byIcon(Icons.auto_awesome_rounded), GenieRoute),
  };

  demos.forEach((title, demo) {
    final (trigger, routeType) = demo;
    testWidgets('"$title" opens with its effect and closes cleanly', (tester) async {
      await start(tester);
      await tester.tap(trigger);
      await fly(tester);
      expect(routeOf(tester, title).runtimeType, routeType);

      await tester.tap(find.byTooltip('Đóng'));
      await fly(tester);
      expect(find.text(title), findsNothing);
      expect(find.text('Hero siêu thực'), findsOneWidget);
    });
  });

  testWidgets('survives a rotation while the new page is open', (tester) async {
    await start(tester);
    await tester.tap(find.byIcon(Icons.water_drop_rounded));
    await fly(tester);
    tester.view.physicalSize = const Size(2000, 390);
    await tester.pump();
    await tester.tap(find.byTooltip('Đóng'));
    await fly(tester);
    expect(find.text('Dưới mặt nước'), findsNothing);
  });
}
