import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// The folders the system gives to the app.
enum AppFolder {
  documents('Tài liệu', 'Dữ liệu của người dùng, được sao lưu', canEdit: true),
  temporary('Tạm', 'Hệ thống có thể xoá bất cứ lúc nào', canEdit: true, isDisposable: true),
  cache('Bộ nhớ đệm', 'Tải lại được, hệ thống xoá khi thiếu chỗ',
      canEdit: true, isDisposable: true),
  support('Hỗ trợ', 'Dữ liệu nội bộ của app, chỉ xem'),
  library('Thư viện', 'Cài đặt và dữ liệu của iOS, chỉ xem'),
  external('Bộ nhớ ngoài', 'Thư mục riêng của app trên thẻ nhớ', canEdit: true);

  const AppFolder(this.title, this.hint, {this.canEdit = false, this.isDisposable = false});

  final String title;
  final String hint;

  /// Whether the demo may add and delete here. Elsewhere that could break the app.
  final bool canEdit;

  /// Holds nothing that has to be kept.
  final bool isDisposable;

  Future<Directory?> _locate() async => switch (this) {
        documents => getApplicationDocumentsDirectory(),
        temporary => getTemporaryDirectory(),
        cache => getApplicationCacheDirectory(),
        support => getApplicationSupportDirectory(),
        // Each of these only exists on one system.
        library => Platform.isIOS || Platform.isMacOS ? getLibraryDirectory() : null,
        external => Platform.isAndroid ? getExternalStorageDirectory() : null,
      };
}

typedef FindFolders = Future<Map<AppFolder, Directory>> Function();

/// The folders that this device has, each place only once.
Future<Map<AppFolder, Directory>> findAppFolders() async {
  final folders = <AppFolder, Directory>{};
  for (final folder in AppFolder.values) {
    final directory = await folder._locate();
    // On Android the temporary folder and the cache are the same.
    if (directory == null || folders.values.any((other) => other.path == directory.path)) continue;
    // The system names the folder but does not always create it.
    folders[folder] = await directory.create(recursive: true);
  }
  return folders;
}

/// Size and number of all files in [directory], leaving out what cannot be read.
Future<({int bytes, int files})> measureFolder(Directory directory) async {
  var bytes = 0;
  var files = 0;
  final entities = directory
      .list(recursive: true, followLinks: false)
      .handleError((_) {}, test: (error) => error is FileSystemException);
  await for (final entity in entities) {
    if (entity is! File) continue;
    try {
      bytes += await entity.length();
      files++;
    } on FileSystemException {
      continue; // Gone in the meantime.
    }
  }
  return (bytes: bytes, files: files);
}

/// Deletes everything in [directory] but not the folder itself. Returns how many things could not
/// be deleted.
Future<int> emptyFolder(Directory directory) async {
  var failed = 0;
  for (final entity in await directory.list(followLinks: false).toList()) {
    try {
      await entity.delete(recursive: true);
    } on FileSystemException {
      failed++;
    }
  }
  return failed;
}
