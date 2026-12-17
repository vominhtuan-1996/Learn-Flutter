import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:learnflutter/features/files/app_folder.dart';
import 'package:learnflutter/features/files/file_kind.dart';
import 'package:learnflutter/features/files/file_preview_screen.dart';
import 'package:learnflutter/features/files/widgets/file_tile.dart';
import 'package:path/path.dart' as p;

/// Returns nothing when the user changes their mind.
Future<List<File>> pickFiles() async {
  final result = await FilePicker.platform.pickFiles(allowMultiple: true);
  return [
    for (final file in result?.files ?? const <PlatformFile>[])
      if (file.path case final path?) File(path),
  ];
}

/// Takes files from the device, shows them and keeps copies in the app.
class PickFileScreen extends StatefulWidget {
  const PickFileScreen({super.key, this.pick = pickFiles, this.find = findAppFolders});

  final Future<List<File>> Function() pick;
  final FindFolders find;

  @override
  State<PickFileScreen> createState() => _PickFileScreenState();
}

class _PickFileScreenState extends State<PickFileScreen> {
  final List<File> _files = [];
  bool _isPicking = false;

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pick() async {
    setState(() => _isPicking = true);
    var picked = const <File>[];
    var failed = false;
    try {
      picked = await widget.pick();
    } on Exception {
      failed = true;
    }
    if (!mounted) return;
    final known = {for (final file in _files) file.path};
    setState(() {
      _isPicking = false;
      _files.addAll(picked.where((file) => known.add(file.path)));
    });
    if (failed) _say('Không mở được bộ chọn file');
  }

  /// The picker only gives a temporary file.
  Future<void> _keep(File file) async {
    final name = p.basename(file.path);
    try {
      final folder = (await widget.find())[AppFolder.documents]!;
      var target = p.join(folder.path, name);
      for (var i = 2; await File(target).exists(); i++) {
        target = p.join(
          folder.path,
          '${p.basenameWithoutExtension(name)} ($i)${p.extension(name)}',
        );
      }
      await file.copy(target);
      if (mounted) _say('Đã lưu ${p.basename(target)} vào Tài liệu');
    } on FileSystemException {
      if (mounted) _say('Không lưu được $name');
    }
  }

  static String _sizeOf(File file) {
    try {
      return formatBytes(file.lengthSync());
    } on FileSystemException {
      return 'File không còn nữa';
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Chọn file')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _isPicking ? null : _pick,
          icon: const Icon(Icons.attach_file_rounded),
          label: const Text('Chọn file'),
        ),
        body: _files.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Chọn một hoặc nhiều file.\nẢnh, SVG, văn bản, GPX và Excel xem được ngay trong app.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.builder(
                padding: EdgeInsets.only(bottom: 88 + MediaQuery.paddingOf(context).bottom),
                itemCount: _files.length,
                itemBuilder: (_, index) {
                  final file = _files[index];
                  return Dismissible(
                    key: ValueKey(file.path),
                    background: ColoredBox(color: Theme.of(context).colorScheme.errorContainer),
                    onDismissed: (_) => setState(() => _files.remove(file)),
                    child: FileTile(
                      entity: file,
                      subtitle: _sizeOf(file),
                      onTap: () => openFile(context, file),
                      trailing: IconButton(
                        tooltip: 'Lưu vào app',
                        onPressed: () => _keep(file),
                        icon: const Icon(Icons.save_alt_rounded),
                      ),
                    ),
                  );
                },
              ),
      );
}
