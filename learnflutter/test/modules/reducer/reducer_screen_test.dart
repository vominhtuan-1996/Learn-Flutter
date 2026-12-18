import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/reducer/reducer_screen.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/cubit/base_loading_cubit.dart';

Future<void> _pumpScreen(WidgetTester tester) async {
  await tester.pumpWidget(
    BlocProvider(
      create: (_) => BaseLoadingCubit(),
      child: const MaterialApp(home: ReducerScreen()),
    ),
  );
}

void main() {
  testWidgets('should increment by the selected step and undo it',
      (tester) async {
    await _pumpScreen(tester);

    await tester.tap(find.text('±5'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Increment(5)'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('should clamp a typed value and reject non-numbers',
      (tester) async {
    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField), '999');
    await tester.tap(find.text('Set'));
    await tester.pump();
    expect(find.text('50'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '-');
    await tester.tap(find.text('Set'));
    await tester.pump();
    expect(find.text('Nhập số nguyên'), findsOneWidget);
  });
}
