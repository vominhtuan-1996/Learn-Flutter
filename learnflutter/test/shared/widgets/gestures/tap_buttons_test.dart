import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/shared/widgets/gestures/tap_builder/tap_animated_button_builder.dart';
import 'package:learnflutter/shared/widgets/gestures/tap_builder/tap_delayed_pressed_button_builder.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('AnimatedTapButtonBuilder gọi onTap khi bật, không gọi khi isEnabled=false', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(AnimatedTapButtonBuilder(
      haptic: TapHaptic.none,
      onTap: () => taps++,
      padding: const EdgeInsets.all(20),
      child: const Text('btn'),
    )));
    await tester.tap(find.text('btn'));
    await tester.pumpAndSettle();
    expect(taps, 1);

    await tester.pumpWidget(_wrap(AnimatedTapButtonBuilder(
      isEnabled: false,
      onTap: () => taps++,
      padding: const EdgeInsets.all(20),
      child: const Text('btn'),
    )));
    await tester.tap(find.text('btn'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('TapDelayedPressedButton không gọi onPressed khi isEnabled=false', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(_wrap(TapDelayedPressedButton(
      minPressedDuration: const Duration(milliseconds: 100),
      onPressed: () => pressed++,
      child: const Text('d'),
    )));
    await tester.tap(find.text('d'));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(pressed, 1);

    await tester.pumpWidget(_wrap(TapDelayedPressedButton(
      isEnabled: false,
      onPressed: () => pressed++,
      child: const Text('d'),
    )));
    await tester.tap(find.text('d'), warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(pressed, 1);
  });
}
