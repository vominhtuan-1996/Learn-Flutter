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

  testWidgets('AnimatedTapButtonBuilder: kéo nghiêng rồi thả trong nút vẫn tap, thả ngoài thì không', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(AnimatedTapButtonBuilder(
      haptic: TapHaptic.none,
      onTap: () => taps++,
      padding: const EdgeInsets.all(40),
      child: const Text('tilt'),
    )));
    final center = tester.getCenter(find.text('tilt'));

    // Kéo 30px (> pan slop) nhưng vẫn trong nút.
    final inside = await tester.startGesture(center);
    await inside.moveBy(const Offset(30, 0));
    await tester.pump();
    await inside.up();
    await tester.pumpAndSettle();
    expect(taps, 1);

    // Kéo ra hẳn ngoài nút rồi thả.
    final outside = await tester.startGesture(center);
    await outside.moveBy(const Offset(0, 400));
    await tester.pump();
    await outside.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('AnimatedTapButtonBuilder báo semantics là button, disabled khi tắt', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_wrap(AnimatedTapButtonBuilder(
      isEnabled: false,
      onTap: () {},
      padding: const EdgeInsets.all(8),
      child: const Text('sem'),
    )));
    final data = tester.getSemantics(find.text('sem')).getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isEnabled, isNot(true));
    handle.dispose();
  });
}
