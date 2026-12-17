import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_animation_screen.dart';

void main() {
  final icon = find.byIcon(Icons.rounded_corner_rounded);
  Rect artRect(WidgetTester tester) =>
      tester.getRect(find.ancestor(of: icon, matching: find.byType(ClipRRect)).first);

  testWidgets('artwork grows into the detail screen without overshooting, then flies back',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HeroGalleryScreen()));
    final card = artRect(tester);

    await tester.tap(icon);
    await tester.pump();
    var previousWidth = card.width;
    for (var elapsed = 0; elapsed < 480; elapsed += 40) {
      await tester.pump(const Duration(milliseconds: 40));
      final width = artRect(tester).width;
      expect(width, inInclusiveRange(previousWidth - 0.01, 390.01));
      previousWidth = width;
    }
    await tester.pumpAndSettle();
    expect(artRect(tester), const Rect.fromLTWH(0, 0, 390, 844 * 0.45));
    expect(find.textContaining('BorderRadius.lerp'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(artRect(tester), card);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skips the flight when the system disables animations', (tester) async {
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: const HeroGalleryScreen(),
    ));
    await tester.tap(icon);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('BorderRadius.lerp').hitTestable(), findsOneWidget);
  });
}
