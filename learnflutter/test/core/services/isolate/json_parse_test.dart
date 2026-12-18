import 'dart:async';
import 'dart:io' show sleep;
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/services/isolate/json_parse.dart';

void main() {
  group('parseJson', () {
    test('should emit every element of a JSON array in order', () async {
      final items = await parseJson('[{"id":1,"title":"a"},{"id":2}]').toList();

      expect(items, [
        {'id': 1, 'title': 'a'},
        {'id': 2},
      ]);
    });

    test('should keep null elements instead of ending the stream early',
        () async {
      final items = await parseJson('[1,null,2]').toList();

      expect(items, [1, null, 2]);
    });

    test('should complete with no elements for an empty array', () async {
      expect(await parseJson('[]').toList(), isEmpty);
    });

    test('should throw RemoteError when JSON is malformed', () async {
      await expectLater(
          parseJson('[{"id":').toList(), throwsA(isA<RemoteError>()));
    });

    test('should throw RemoteError when JSON is not an array', () async {
      await expectLater(
          parseJson('{"id":1}').toList(), throwsA(isA<RemoteError>()));
    });

    test('should stop cleanly when the listener cancels early', () async {
      final first = await parseJson('[1,2,3]').first;

      expect(first, 1);
    });
  });

  group('parseJson advanced options', () {
    test('should map items inside the isolate when mapper is given', () async {
      final titles = await parseJson<String>(
        '[{"title":"a"},{"title":"b"}]',
        mapper: _title,
      ).toList();

      expect(titles, ['a', 'b']);
    });

    test(
        'should emit every item in order when batchSize does not divide the length',
        () async {
      final items = await parseJson<int>('[1,2,3,4,5]', batchSize: 2).toList();

      expect(items, [1, 2, 3, 4, 5]);
    });

    test('should throw ArgumentError when batchSize is below 1', () async {
      await expectLater(
        parseJson('[1]', batchSize: 0).toList(),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('should throw RemoteError when mapper throws', () async {
      await expectLater(
        parseJson<String>('[1]', mapper: _title).toList(),
        throwsA(isA<RemoteError>()),
      );
    });

    test('should throw TimeoutException when parsing exceeds timeout',
        () async {
      await expectLater(
        parseJson<int>(
          '[1,2,3]',
          mapper: _slowIdentity,
          timeout: const Duration(milliseconds: 50),
        ).toList(),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('should finish normally when parsing completes before timeout',
        () async {
      final items = await parseJson<int>(
        '[1,2]',
        timeout: const Duration(seconds: 5),
      ).toList();

      expect(items, [1, 2]);
    });
  });
}

String _title(dynamic item) =>
    (item as Map<String, dynamic>)['title'] as String;

int _slowIdentity(dynamic item) {
  sleep(const Duration(milliseconds: 200));
  return item as int;
}
