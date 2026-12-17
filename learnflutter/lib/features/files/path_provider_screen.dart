import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/features/files/app_folder.dart';
import 'package:learnflutter/features/files/file_browser_screen.dart';
import 'package:learnflutter/features/files/file_kind.dart';

typedef _Usage = ({Directory directory, int bytes, int files});

/// Where the folders of the app are, and how much is in them.
class PathProviderScreen extends StatefulWidget {
  const PathProviderScreen({super.key, this.find = findAppFolders});

  final FindFolders find;

  @override
  State<PathProviderScreen> createState() => _PathProviderScreenState();
}

class _PathProviderScreenState extends State<PathProviderScreen> {
  Map<AppFolder, _Usage>? _usages;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  Future<void> _measure() async {
    final folders = await widget.find();
    final usages = <AppFolder, _Usage>{};
    for (final MapEntry(key: folder, value: directory) in folders.entries) {
      final size = await measureFolder(directory);
      usages[folder] = (directory: directory, bytes: size.bytes, files: size.files);
    }
    if (mounted) setState(() => _usages = usages);
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _empty(AppFolder folder, _Usage usage) async {
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Dọn thư mục ${folder.title}?'),
        content: Text('Xoá ${usage.files} file, ${formatBytes(usage.bytes)}. Không hoàn tác được.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Dọn')),
        ],
      ),
    );
    if (isSure != true) return;
    final failed = await emptyFolder(usage.directory);
    await _measure();
    if (mounted) _say(failed == 0 ? 'Đã dọn xong' : 'Đã dọn, còn $failed mục đang được dùng');
  }

  Future<void> _browse(AppFolder folder) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FileBrowserScreen(initial: folder, find: widget.find),
      ),
    );
    await _measure();
  }

  @override
  Widget build(BuildContext context) {
    final usages = _usages;
    return Scaffold(
      appBar: AppBar(title: const Text('Path Provider')),
      body: usages == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _measure,
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.paddingOf(context).bottom),
                children: [
                  for (final MapEntry(key: folder, value: usage) in usages.entries)
                    _buildCard(
                      folder,
                      usage,
                      usages.values.map((usage) => usage.bytes).reduce(math.max),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildCard(AppFolder folder, _Usage usage, int largest) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _browse(folder),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(folder.title, style: text.titleMedium)),
                  Text(formatBytes(usage.bytes), style: text.titleMedium),
                ],
              ),
              Text('${folder.hint} · ${usage.files} file', style: text.bodySmall),
              const SizedBox(height: 10),
              // Against the largest folder. Some folders lie within others, so there is no total.
              TweenAnimationBuilder(
                tween: Tween(end: largest == 0 ? 0.0 : usage.bytes / largest),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, share, __) => LinearProgressIndicator(
                  value: share,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 10),
              Text(usage.directory.path, style: text.bodySmall),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (folder.isDisposable && usage.files > 0)
                    TextButton(onPressed: () => _empty(folder, usage), child: const Text('Dọn')),
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: usage.directory.path));
                      if (mounted) _say('Đã chép đường dẫn');
                    },
                    child: const Text('Chép đường dẫn'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
