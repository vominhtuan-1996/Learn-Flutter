import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/utils/device_dimension.dart';
import 'package:learnflutter/features/home/home_aniamtion.dart';

void main() {
  Future<List<int>> show(WidgetTester tester, {required int current}) async {
    final tapped = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(builder: (context) {
          DeviceDimension().initValue(context);
          return Scaffold(
            bottomNavigationBar: CustomBottomNav(currentIndex: current, onChanged: tapped.add),
          );
        }),
      ),
    );
    await tester.pumpAndSettle();
    return tapped;
  }

  testWidgets('bottom nav reports the item that is tapped', (tester) async {
    final tapped = await show(tester, current: 0);
    await tester.tap(find.byIcon(Icons.home_outlined).at(1));
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.tap(find.byIcon(Icons.person_outline));
    expect(tapped, [1, 2, 3]);
  });

  testWidgets('only the current item stands out', (tester) async {
    await show(tester, current: 2);
    double scaleOf(IconData icon) => tester
        .widget<AnimatedScale>(
          find.ancestor(of: find.byIcon(icon), matching: find.byType(AnimatedScale)),
        )
        .scale;
    expect(tester.widget<Icon>(find.byIcon(Icons.favorite_border)).color, const Color(0xFFD0024F));
    expect(tester.widget<Icon>(find.byIcon(Icons.person_outline)).color, Colors.grey);
    expect(scaleOf(Icons.favorite_border), 1.25);
    expect(scaleOf(Icons.person_outline), 1.0);
  });
}
