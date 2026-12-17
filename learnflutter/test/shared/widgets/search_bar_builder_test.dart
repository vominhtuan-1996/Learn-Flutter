import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/shared/widgets/inputs/search_bar/page/search_bar_builder.dart';

void main() {
  const pause = Duration(milliseconds: 350);
  final queries = <String>[];
  setUp(queries.clear);

  Widget bar({
    Future<List<dynamic>> Function(String query)? fetch,
    ValueChanged<dynamic>? onTap,
    ValueChanged<String>? onSubmitted,
  }) =>
      SearchBarBuilder(
        getSuggestions: (query) {
          queries.add(query);
          return fetch?.call(query) ?? Future.value(['$query 1', '$query 2']);
        },
        childBuilder: (_, data) => ListTile(title: Text('$data')),
        onTapChildBuilder: onTap,
        onSubmitted: onSubmitted,
      );

  Future<void> open(WidgetTester tester, List<Widget> bars) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Column(children: bars))));
    await tester.tap(find.byType(SearchBar).first);
    await tester.pumpAndSettle();
  }

  Finder field() => find.byType(TextField).last;

  testWidgets('waits for a pause in typing and fetches once', (tester) async {
    await open(tester, [bar()]);
    for (final text in ['a', 'ab', 'abc']) {
      await tester.enterText(field(), text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(queries, isEmpty);
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    await tester.pump(pause);
    await tester.pump();
    expect(queries, ['abc']);
    expect(find.text('abc 1'), findsOneWidget);
  });

  testWidgets('ignores an old answer that arrives late', (tester) async {
    final answers = {'old': Completer<List<dynamic>>(), 'new': Completer<List<dynamic>>()};
    await open(tester, [bar(fetch: (query) => answers[query]!.future)]);
    await tester.enterText(field(), 'old');
    await tester.pump(pause);
    await tester.enterText(field(), 'new');
    await tester.pump(pause);
    answers['new']!.complete(['new result']);
    await tester.pump();
    answers['old']!.complete(['old result']);
    await tester.pump();
    expect(find.text('new result'), findsOneWidget);
    expect(find.text('old result'), findsNothing);
  });

  testWidgets('clearing the text removes suggestions at once', (tester) async {
    await open(tester, [bar()]);
    await tester.enterText(field(), 'abc');
    await tester.pump(pause);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.text('abc 1'), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });

  testWidgets('tapping a suggestion closes the view, fills the bar and reports it', (tester) async {
    Object? tapped;
    await open(tester, [bar(onTap: (value) => tapped = value)]);
    await tester.enterText(field(), 'abc');
    await tester.pump(pause);
    await tester.pump();
    await tester.tap(find.text('abc 2'));
    await tester.pumpAndSettle();
    expect(tapped, 'abc 2');
    expect(find.text('abc 1'), findsNothing);
    expect(find.widgetWithText(SearchBar, 'abc 2'), findsOneWidget);
  });

  testWidgets('submitting closes the view and reports the query', (tester) async {
    String? submitted;
    await open(tester, [bar(onSubmitted: (value) => submitted = value)]);
    await tester.enterText(field(), 'abc');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(submitted, 'abc');
    expect(find.byType(TextField), findsOneWidget); // only the bar's own field is left
  });

  testWidgets('offers a retry after a failure and says when nothing matches', (tester) async {
    var fails = true;
    await open(tester, [
      bar(fetch: (_) async => fails ? throw StateError('offline') : <dynamic>[]),
    ]);
    await tester.enterText(field(), 'abc');
    await tester.pump(pause);
    await tester.pump();
    expect(find.text('Không tải được gợi ý'), findsOneWidget);
    fails = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pump(pause);
    await tester.pump();
    expect(find.text('Không tìm thấy kết quả'), findsOneWidget);
  });

  testWidgets('two bars on one screen do not share results', (tester) async {
    await open(tester, [bar(), bar()]);
    await tester.enterText(field(), 'abc');
    await tester.pump(pause);
    await tester.pump();
    await tester.tap(find.text('abc 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SearchBar).last);
    await tester.pumpAndSettle();
    expect(find.text('abc 2'), findsNothing);
  });

  testWidgets('leaving mid-request does not throw', (tester) async {
    final answer = Completer<List<dynamic>>();
    await open(tester, [bar(fetch: (_) => answer.future)]);
    await tester.enterText(field(), 'abc');
    await tester.pump(pause);
    await tester.pumpWidget(const SizedBox());
    answer.complete(['late']);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
