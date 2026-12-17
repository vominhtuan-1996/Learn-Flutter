import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnflutter/features/setting/cubit/setting_cubit.dart';
import 'package:learnflutter/shared/widgets/display/app_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<Text> pumpText(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(BlocProvider(
      create: (_) => SettingThemeCubit(),
      child: MaterialApp(home: Scaffold(body: child)),
    ));
    return tester.widget<Text>(find.byType(Text));
  }

  testWidgets('AppText without colour or style is visible (onSurface, not transparent)',
      (tester) async {
    final text = await pumpText(tester, const AppText('Xin chào'));
    expect(text.style?.color, isNotNull);
    expect(text.style!.color!.a, greaterThan(0));
    expect(text.style!.color, isNot(Colors.transparent));
  });

  testWidgets('explicit colour still wins', (tester) async {
    final text = await pumpText(tester, const AppText('A', color: Colors.red));
    expect(text.style?.color, Colors.red);
  });
}
