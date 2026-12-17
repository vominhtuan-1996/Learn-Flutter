import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/utils/device_dimension.dart';
import 'package:learnflutter/features/test_screen/catalog/demo_catalog.dart';
import 'package:learnflutter/features/test_screen/catalog/demo_item.dart';
import 'package:learnflutter/features/test_screen/widgets/demo_catalog_view.dart';
import 'package:learnflutter/shared/widgets/inputs/search_bar/cubit/search_bar_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  List<String> titles(String query) => [
        for (final g in searchDemos(demoCatalog, query))
          ...g.items.map((i) => i.title)
      ];

  test('lists each route once and keeps groups in A-Z order', () {
    final routes = [
      for (final g in demoCatalog)
        ...g.items.map((i) => i.route).whereType<String>(),
    ];
    expect(routes.toSet().length, routes.length);
    final names = demoCatalog.map((g) => g.title).toList();
    expect(names, [...names]..sort());
  });

  test('matches Vietnamese keywords with or without accents', () {
    expect(titles('ban do'), isNotEmpty);
    expect(titles('ban do'), titles('BẢN ĐỒ'));
    expect(titles('ban do'), contains('Vietnam Map'));
  });

  test('requires every word and returns nothing for an unknown keyword', () {
    expect(titles('map offline'), contains('Offline MBTiles Map'));
    expect(titles('map offline'), isNot(contains('Vietnam Map')));
    expect(titles('zzzz'), isEmpty);
    expect(searchDemos(demoCatalog, '   '), demoCatalog);
  });

  testWidgets('filters by search text and by chip', (tester) async {
    const groups = [
      DemoGroup('Alpha', Icons.map, Colors.blue, keywords: '', items: [
        DemoItem('One', 'first', route: '/one'),
      ]),
      DemoGroup('Beta', Icons.lock, Colors.red, keywords: '', items: [
        DemoItem('Two', 'second', route: '/two'),
      ]),
    ];
    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: (settings) => MaterialPageRoute(
        builder: (_) => settings.name == '/'
            ? const Scaffold(body: DemoCatalogView(groups: groups))
            : Scaffold(body: Text('opened ${settings.name}')),
      ),
    ));
    expect(find.text('One'), findsNothing); // collapsed by default

    await tester.enterText(find.byType(TextField), 'second');
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsOneWidget);
    expect(find.text('Alpha (1)'), findsNothing);

    await tester.tap(find.byTooltip('Xoá từ khoá'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Alpha'));
    await tester.pumpAndSettle();
    expect(find.text('Beta (1)'), findsNothing);

    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(find.text('opened /one'), findsOneWidget);
  });

  for (final group in demoCatalog) {
    testWidgets('renders every item of ${group.title}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(BlocProvider(
        create: (_) => SearchCubit(),
        child: MaterialApp(home: Builder(builder: (context) {
          DeviceDimension().initValue(context);
          return Scaffold(body: DemoCatalogView(groups: [group]));
        })),
      ));
      await tester.tap(find.widgetWithText(FilterChip, group.title));
      // Not pumpAndSettle: some inline demos animate forever.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(find.byType(ListTile), findsAtLeastNWidgets(group.items.length));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
