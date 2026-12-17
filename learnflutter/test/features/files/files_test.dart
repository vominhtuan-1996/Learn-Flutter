import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:learnflutter/core/storage/hive_demo/model/person.dart';
import 'package:learnflutter/core/storage/hive_demo/screen/info_screen.dart';
import 'package:learnflutter/features/excel/excel_screen.dart';
import 'package:learnflutter/features/files/app_folder.dart';
import 'package:learnflutter/features/files/file_browser_screen.dart';
import 'package:learnflutter/features/files/file_kind.dart';
import 'package:learnflutter/features/files/file_preview_screen.dart';
import 'package:learnflutter/features/files/gpx_track.dart';
import 'package:learnflutter/features/files/path_provider_screen.dart';
import 'package:learnflutter/features/files/pick_file_screen.dart';
import 'package:learnflutter/features/files/widgets/file_previews.dart';

const _gpx = '<gpx><trk><trkseg><trkpt lat="10" lon="106"/><trkpt lat="11" lon="106"/>'
    '<trkpt lat="x" lon="106"/></trkseg></trk></gpx>';
const _svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10">'
    '<path d="M1 1 L9 9 Z" fill="red"/></svg>';

void main() {
  late Directory root;
  late Directory documents;
  late Directory cache;

  setUp(() {
    root = Directory.systemTemp.createTempSync('files_test');
    documents = Directory('${root.path}/documents')..createSync();
    cache = Directory('${root.path}/cache')..createSync();
    File('${documents.path}/note.txt').writeAsStringSync('xin chào');
    File('${documents.path}/box.hive').writeAsStringSync('');
    Directory('${documents.path}/trip').createSync();
    File('${documents.path}/trip/way.gpx').writeAsStringSync(_gpx);
    File('${cache.path}/old.bin').writeAsBytesSync(Uint8List(2048));
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<Map<AppFolder, Directory>> folders() async =>
      {AppFolder.documents: documents, AppFolder.cache: cache};

  /// Lets real file access finish, which the fake clock of the test does not.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 24; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  test('sizes and kinds', () {
    expect([0, 1023, 1536, 20 * 1024, 5 << 30].map(formatBytes),
        ['0 B', '1023 B', '1,5 KB', '20 KB', '5,0 GB']);
    expect(FileKind.of(File('a/B.PNG')), FileKind.image);
    expect(FileKind.of(File('noextension')), FileKind.other);
    expect(FileKind.of(Directory('a.png')), FileKind.folder);
  });

  test('a track has a length, and needs points', () {
    final track = GpxTrack.parse(_gpx);
    expect(track.points, hasLength(2));
    expect(track.kilometers, closeTo(111.2, 0.1)); // One degree of latitude.
    expect(track.pathIn(const Size(100, 100)).getBounds().height, closeTo(100, 0.1));
    expect(() => GpxTrack.parse('<gpx/>'), throwsFormatException);
    expect(() => GpxTrack.parse('not xml'), throwsFormatException);
  });

  test('only drawings made of plain paths draw themselves', () {
    expect(SvgOutline.parse(_svg)!.size, const Size(10, 10));
    expect(SvgOutline.parse('<svg viewBox="0 0 9 9"><circle r="2"/></svg>'), isNull);
    expect(SvgOutline.parse(_svg.replaceFirst('<path', '<path transform="scale(2)"')), isNull);
    expect(() => SvgOutline.parse('<html/>'), throwsFormatException);
  });

  test('measuring and emptying a folder', () async {
    expect(await measureFolder(root), (bytes: 2048 + _gpx.length + 9, files: 4));
    expect(await emptyFolder(cache), 0);
    expect(cache.existsSync(), isTrue);
    expect(cache.listSync(), isEmpty);
  });

  testWidgets('browsing: into a folder, back out, adding and deleting', (tester) async {
    await tester.pumpWidget(MaterialApp(home: FileBrowserScreen(find: folders)));
    await settle(tester);
    expect(find.text('trip').evaluate(), isNotEmpty);
    expect(find.text('1 mục').evaluate(), isNotEmpty);

    await tester.tap(find.text('trip'));
    await settle(tester);
    expect(find.text('way.gpx').evaluate(), isNotEmpty);
    await tester.binding.handlePopRoute(); // Goes up, does not leave.
    await settle(tester);
    expect(find.text('note.txt').evaluate(), isNotEmpty);

    await tester.tap(find.byTooltip('Thêm'));
    await settle(tester);
    await tester.tap(find.text('Ghi chú'));
    await settle(tester);
    for (final (name, problem) in const [
      ('note', 'Tên này đã có'),
      ('../x', 'Tên có ký tự không dùng được'),
      ('.x', 'Tên có ký tự không dùng được'),
    ]) {
      await tester.enterText(find.byType(TextField), name);
      await tester.pump();
      expect(find.text(problem), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), 'mới');
    await tester.pump();
    await tester.tap(find.text('Tạo'));
    await settle(tester);
    expect(File('${documents.path}/mới.txt').existsSync(), isTrue);

    // An open database can be looked at but not deleted.
    final menus = find.byType(PopupMenuButton<VoidCallback>);
    await tester
        .tap(find.descendant(of: find.widgetWithText(ListTile, 'box.hive'), matching: menus));
    await settle(tester);
    expect(find.text('Xoá'), findsNothing);
    await tester.tapAt(Offset.zero);
    await settle(tester);

    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'trip'), matching: menus));
    await settle(tester);
    await tester.tap(find.text('Xoá'));
    await settle(tester);
    expect(find.textContaining('1 mục bên trong'), findsOneWidget);
    await tester.tap(find.text('Xoá'));
    await settle(tester);
    expect(Directory('${documents.path}/trip').existsSync(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('folders show their size, and the cache can be emptied', (tester) async {
    await tester.pumpWidget(MaterialApp(home: PathProviderScreen(find: folders)));
    await settle(tester);
    expect(find.text('2,0 KB'), findsOneWidget);
    expect(find.text('Dọn'), findsOneWidget); // Not for documents.
    await tester.tap(find.text('Dọn'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Dọn'));
    await settle(tester);
    expect(cache.listSync(), isEmpty);
    expect(find.text('0 B'), findsOneWidget);
  });

  testWidgets('every preview shows the file, or says what is wrong', (tester) async {
    for (final (name, content, shown) in const [
      ('a.txt', 'nội dung', 'nội dung'),
      ('empty.txt', '', '(File trống)'),
      ('a.gpx', _gpx, '111,19 km'),
      ('bad.gpx', '<gpx/>', 'File không đúng định dạng'),
      ('bad.svg', 'hello', 'File không đúng định dạng'),
      ('bad.png', 'hello', 'Không xem được file này'),
    ]) {
      final file = File('${root.path}/$name')..writeAsStringSync(content);
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: FilePreviewScreen(file: file)));
      await settle(tester);
      expect(find.textContaining(shown), findsOneWidget, reason: name);
    }
    final drawing = File('${root.path}/a.svg')..writeAsStringSync(_svg);
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: FilePreviewScreen(file: drawing)));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(PreviewProblem), findsNothing);
    final missing = File('${root.path}/missing.txt');
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: FilePreviewScreen(file: missing)));
    await settle(tester);
    expect(find.text('Không đọc được file'), findsOneWidget);
  });

  testWidgets('picking: cancel, the same file twice, a failure, keeping a copy', (tester) async {
    var answer = () async => <File>[];
    await tester.pumpWidget(MaterialApp(home: PickFileScreen(pick: () => answer(), find: folders)));
    Future<void> pick() async {
      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
    }

    await pick();
    expect(find.byType(ListTile), findsNothing);
    final picked = File('${root.path}/note.txt')..writeAsStringSync('khác');
    answer = () async => [picked, File('${root.path}/gone.pdf')];
    await pick();
    await pick();
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('File không còn nữa'), findsOneWidget);

    await tester.tap(find.byTooltip('Lưu vào app').first);
    await settle(tester);
    // The note that was there before is still the same.
    expect(File('${documents.path}/note.txt').readAsStringSync(), 'xin chào');
    expect(File('${documents.path}/note (2).txt').readAsStringSync(), 'khác');

    answer = () async => throw PlatformException(code: 'denied');
    await pick();
    expect(find.text('Không mở được bộ chọn file'), findsOneWidget);
  });

  testWidgets('the sheet works out formulas while typing', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ExcelScreen()));
    await settle(tester);
    expect(find.text('151200'), findsOneWidget);
    await tester.tap(find.text('2').last); // Not the row number, but the amount of coffee.
    await tester.pump();
    await tester.enterText(find.byType(TextField), '1');
    await tester.pump();
    expect(find.text('151200'), findsNothing);
    expect(find.text('139000'), findsWidgets);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '3'); // One down.

    final broken = File('${root.path}/broken.xlsx')..writeAsStringSync('no');
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: ExcelScreen(file: broken)));
    await settle(tester);
    expect(find.text('Không đọc được broken.xlsx'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('people: add, check, edit, find, delete and undo', (tester) async {
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(PersonAdapter());
    final box =
        (await tester.runAsync(() => Hive.openBox<dynamic>('people', bytes: Uint8List(0))))!;
    await tester.pumpWidget(MaterialApp(home: InfoScreen(box: box)));
    Future<void> fill(String name, String country) async {
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, name);
      await tester.enterText(fields.last, country);
      await tester.tap(find.text('Lưu'));
      await settle(tester);
    }

    for (final (name, country) in const [('An', 'Huế'), ('Bình', 'Đà Lạt')]) {
      await tester.tap(find.byTooltip('Thêm người'));
      await settle(tester);
      await fill(' ', '');
      expect(find.text('Không được để trống'), findsNWidgets(2));
      await fill(name, country);
    }
    expect(box.length, 2);

    await tester.tap(find.text('An'));
    await settle(tester);
    await fill('An', 'Hội An');
    expect(find.text('Hội An'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'đà');
    await tester.pump();
    expect(find.byType(ListTile), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();

    await tester.drag(find.text('An'), const Offset(-600, 0));
    await settle(tester);
    expect(box.length, 1);
    await tester.tap(find.text('Hoàn tác'));
    await settle(tester);
    expect((box.getAt(0) as Person).name, 'An');
    expect(
        tester.getTopLeft(find.text('An')).dy, lessThan(tester.getTopLeft(find.text('Bình')).dy));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(box.close);
  });
}
