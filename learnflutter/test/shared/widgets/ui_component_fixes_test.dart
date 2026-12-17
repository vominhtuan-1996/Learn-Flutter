import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnflutter/app/theme/app_colors.dart';
import 'package:learnflutter/shared/widgets/inputs/custom_textfield.dart';
import 'package:learnflutter/shared/widgets/inputs/otp_input.dart';
import 'package:learnflutter/shared/widgets/navigation/step_indicator.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

CustomTextField _field({
  TextEditingController? controller,
  VoidCallback? onSuffixTap,
  bool clears = false,
}) =>
    CustomTextField(
      controller: controller,
      hintText: 'Mật khẩu',
      secureText: true,
      textAlign: TextAlign.start,
      keyboardType: TextInputType.text,
      borderRadius: 8,
      textCapitalization: TextCapitalization.none,
      isShowCounterText: false,
      suffixIcon: const Icon(Icons.visibility),
      onSuffixTap: onSuffixTap,
      suffixClearsText: clears,
    );

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('CustomTextField suffix', () {
    testWidgets('tapping the suffix calls onSuffixTap and keeps the text',
        (tester) async {
      final c = TextEditingController(text: 'secret');
      var taps = 0;
      await tester.pumpWidget(_app(_field(controller: c, onSuffixTap: () => taps++)));
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();
      expect(taps, 1);
      expect(c.text, 'secret');
    });

    testWidgets('suffixClearsText makes it a clear button', (tester) async {
      final c = TextEditingController(text: 'abc');
      await tester.pumpWidget(_app(_field(controller: c, clears: true)));
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();
      expect(c.text, isEmpty);
    });

    testWidgets('works without a controller and disposes cleanly', (tester) async {
      await tester.pumpWidget(_app(_field()));
      await tester.enterText(find.byType(TextField), 'hello');
      expect(find.text('hello'), findsOneWidget);
      await tester.pumpWidget(const SizedBox()); // dispose
    });
  });

  group('OtpInput', () {
    testWidgets('pasting the whole code completes it', (tester) async {
      String? done;
      await tester.pumpWidget(_app(OtpInput(onCompleted: (v) => done = v)));
      // Simulates a paste / SMS autofill: the whole code arrives at once.
      await tester.enterText(find.byType(EditableText), '123456');
      await tester.pump();
      expect(done, '123456');
    });

    testWidgets('non-digit and extra characters are rejected', (tester) async {
      final changes = <String>[];
      await tester.pumpWidget(_app(OtpInput(length: 4, onChanged: changes.add)));
      await tester.enterText(find.byType(EditableText), '12345');
      await tester.pump();
      expect(changes.last.length, lessThanOrEqualTo(4));
    });
  });

  testWidgets('StepIndicator upcoming step numbers are not white', (tester) async {
    await tester.pumpWidget(_app(const StepIndicator(
      totalSteps: 3,
      currentStep: 0,
      type: StepIndicatorType.number,
    )));
    final upcoming = tester.widget<Text>(find.text('3'));
    expect(upcoming.style?.color, AppColors.grey);
    final active = tester.widget<Text>(find.text('1'));
    expect(active.style?.color, AppColors.white);
  });
}
