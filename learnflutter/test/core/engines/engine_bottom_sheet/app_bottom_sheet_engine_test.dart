import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/engines/engine_bottom_sheet/engine_bottom_sheet.dart';

Future<void> _open(WidgetTester tester, AppBottomSheetConfig config) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => AppBottomSheetEngine.show(context, config: config),
        child: const Text('open'),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('should size to content when drag is not configured',
      (tester) async {
    await _open(tester, const AppBottomSheetConfig(title: 'Plain'));

    expect(find.text('Plain'), findsOneWidget);
    expect(find.byType(DraggableScrollableSheet), findsNothing);
  });

  testWidgets('should open at initialSize and grow when dragged up',
      (tester) async {
    await _open(
      tester,
      const AppBottomSheetConfig(
        title: 'Draggable',
        drag: AppBottomSheetDragConfig(initialSize: 0.4, snapSizes: [0.4, 0.7]),
      ),
    );
    final sheet = tester.widget<DraggableScrollableSheet>(
        find.byType(DraggableScrollableSheet));
    expect(sheet.initialChildSize, 0.4);
    expect(sheet.snapSizes, [0.4, 0.7]);

    final topBefore = tester.getTopLeft(find.text('Draggable')).dy;
    await tester.drag(find.text('Draggable'), const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('Draggable')).dy, lessThan(topBefore));
  });

  testWidgets('should close and run onTap when an action is tapped',
      (tester) async {
    var tapped = false;
    await _open(
      tester,
      AppBottomSheetConfig(
        title: 'Actions',
        actions: [
          AppBottomSheetActionItem(
            label: 'Share',
            icon: Icons.share,
            onTap: () => tapped = true,
          ),
        ],
      ),
    );

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
    expect(find.text('Actions'), findsNothing);
  });

  testWidgets('should pad the bottom by the home indicator inset',
      (tester) async {
    tester.view.padding =
        FakeViewPadding(bottom: 34 * tester.view.devicePixelRatio);
    addTearDown(tester.view.resetPadding);

    await _open(tester, const AppBottomSheetConfig(title: 'Safe'));

    expect(
      find.byWidgetPredicate((w) =>
          w is Container &&
          w.padding == const EdgeInsets.fromLTRB(20, 8, 20, 54)),
      findsOneWidget,
    );
  });
}
