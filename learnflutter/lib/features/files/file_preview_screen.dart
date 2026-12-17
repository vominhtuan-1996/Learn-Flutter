import 'dart:io';

import 'package:flutter/material.dart';
import 'package:learnflutter/features/excel/excel_screen.dart';
import 'package:learnflutter/features/files/file_kind.dart';
import 'package:learnflutter/features/files/widgets/file_previews.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

/// Shows [file] in the app, or hands it to another app if it cannot.
Future<void> openFile(BuildContext context, File file) async {
  final kind = FileKind.of(file);
  if (!kind.hasPreview) return openElsewhere(context, file);
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          kind == FileKind.sheet ? ExcelScreen(file: file) : FilePreviewScreen(file: file),
    ),
  );
}

Future<void> openElsewhere(BuildContext context, File file) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await OpenFilex.open(file.path);
  final problem = switch (result.type) {
    ResultType.done => null,
    ResultType.noAppToOpen => 'Không có app nào mở được file này',
    ResultType.fileNotFound => 'File không còn nữa',
    ResultType.permissionDenied => 'Chưa có quyền mở file',
    ResultType.error => 'Không mở được file',
  };
  if (problem != null) messenger.showSnackBar(SnackBar(content: Text(problem)));
}

Future<void> shareFile(BuildContext context, File file) async {
  // An iPad shows the sheet next to what has been tapped.
  final box = context.findRenderObject() as RenderBox?;
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path)],
      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}

class FilePreviewScreen extends StatelessWidget {
  const FilePreviewScreen({super.key, required this.file});

  final File file;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(p.basename(file.path)),
          actions: [
            IconButton(
              tooltip: 'Mở bằng app khác',
              onPressed: () => openElsewhere(context, file),
              icon: const Icon(Icons.open_in_new_rounded),
            ),
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Chia sẻ',
                onPressed: () => shareFile(context, file),
                icon: const Icon(Icons.ios_share_rounded),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: switch (FileKind.of(file)) {
            FileKind.image => InteractiveViewer(
                maxScale: 6,
                child: SizedBox.expand(
                  child: Image.file(
                    file,
                    fit: BoxFit.contain,
                    errorBuilder: (_, error, __) => PreviewProblem(error),
                  ),
                ),
              ),
            FileKind.svg => SvgPreview(file),
            FileKind.track => TrackPreview(file),
            _ => TextPreview(file),
          },
        ),
      );
}
