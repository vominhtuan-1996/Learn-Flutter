import 'dart:io';

import 'package:flutter/material.dart';
import 'package:learnflutter/features/files/app_folder.dart';
import 'package:learnflutter/features/files/file_kind.dart';
import 'package:learnflutter/features/files/file_preview_screen.dart';
import 'package:learnflutter/features/files/widgets/file_tile.dart';
import 'package:path/path.dart' as p;

enum _Order {
  name('Theo tên'),
  newest('Mới nhất trước'),
  largest('Lớn nhất trước');

  const _Order(this.title);

  final String title;
}

typedef _Entry = ({FileSystemEntity entity, FileStat stat, int children});

/// Walks through the folders of the app. Files can be opened, shared, added and deleted.
class FileBrowserScreen extends StatefulWidget {
  const FileBrowserScreen({
    super.key,
    this.initial = AppFolder.documents,
    this.find = findAppFolders,
  });

  final AppFolder initial;
  final FindFolders find;

  @override
  State<FileBrowserScreen> createState() => _FileBrowserScreenState();
}

class _FileBrowserScreenState extends State<FileBrowserScreen> {
  Map<AppFolder, Directory> _folders = const {};
  late AppFolder _folder = widget.initial;

  /// Names of the folders below [_folder], down to the one that is shown.
  List<String> _way = const [];
  List<_Entry> _entries = const [];
  bool _isReadable = true;
  _Order _order = _Order.name;

  Directory? get _root => _folders[_folder];

  Directory get _here => Directory(p.joinAll([_root!.path, ..._way]));

  @override
  void initState() {
    super.initState();
    _findFolders();
  }

  Future<void> _findFolders() async {
    final folders = await widget.find();
    if (!mounted) return;
    _folders = folders;
    if (!folders.containsKey(_folder)) _folder = folders.keys.first;
    _read();
  }

  void _read() {
    final entries = <_Entry>[];
    var isReadable = true;
    try {
      for (final entity in _here.listSync(followLinks: false)) {
        entries.add((entity: entity, stat: entity.statSync(), children: _countIn(entity)));
      }
    } on FileSystemException {
      isReadable = false;
    }
    entries.sort(_compare);
    setState(() {
      _entries = entries;
      _isReadable = isReadable;
    });
  }

  static int _countIn(FileSystemEntity entity) {
    if (entity is! Directory) return 0;
    try {
      return entity.listSync(followLinks: false).length;
    } on FileSystemException {
      return 0;
    }
  }

  int _compare(_Entry a, _Entry b) {
    final isFolder = a.entity is Directory;
    if (isFolder != b.entity is Directory) return isFolder ? -1 : 1;
    final result = switch (_order) {
      _Order.name => 0,
      _Order.newest => b.stat.modified.compareTo(a.stat.modified),
      _Order.largest => b.stat.size.compareTo(a.stat.size),
    };
    if (result != 0) return result;
    return a.entity.path.toLowerCase().compareTo(b.entity.path.toLowerCase());
  }

  void _goTo(AppFolder folder, [List<String> way = const []]) {
    _folder = folder;
    _way = way;
    _read();
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _add({required bool isFolder}) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(
        title: isFolder ? 'Thư mục mới' : 'Ghi chú mới',
        taken: {for (final entry in _entries) p.basename(entry.entity.path)},
        extension: isFolder ? '' : '.txt',
      ),
    );
    if (name == null || !mounted) return;
    final path = p.join(_here.path, name);
    try {
      isFolder
          ? Directory(path).createSync()
          : File(path).writeAsStringSync('Ghi chú tạo lúc ${formatTime(DateTime.now())}');
    } on FileSystemException {
      _say('Không tạo được $name');
    }
    _read();
  }

  Future<void> _delete(_Entry entry) async {
    final name = p.basename(entry.entity.path);
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Xoá $name?'),
        content: Text(
          entry.children > 0
              ? 'Xoá cả ${entry.children} mục bên trong. Không hoàn tác được.'
              : 'Không hoàn tác được.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (isSure != true || !mounted) return;
    try {
      entry.entity.deleteSync(recursive: true);
    } on FileSystemException {
      _say('Không xoá được $name');
    }
    _read();
  }

  /// Databases that are open right now.
  static bool _isInUse(FileSystemEntity entity) =>
      const {'.hive', '.lock', '.db'}.contains(p.extension(entity.path));

  @override
  Widget build(BuildContext context) {
    final isReady = _root != null;
    return PopScope(
      canPop: _way.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_folder, _way.sublist(0, _way.length - 1));
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('File trong app'),
          actions: [
            PopupMenuButton(
              tooltip: 'Sắp xếp',
              icon: const Icon(Icons.sort_rounded),
              initialValue: _order,
              onSelected: (order) {
                _order = order;
                if (isReady) _read();
              },
              itemBuilder: (_) => [
                for (final order in _Order.values)
                  PopupMenuItem(value: order, child: Text(order.title)),
              ],
            ),
          ],
        ),
        floatingActionButton: isReady && _folder.canEdit ? _buildAdd() : null,
        body: isReady
            ? Column(
                children: [
                  _buildFolders(),
                  _buildWay(),
                  const Divider(height: 1),
                  Expanded(child: _buildEntries()),
                ],
              )
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Widget _buildAdd() => MenuAnchor(
        menuChildren: [
          MenuItemButton(
            leadingIcon: const Icon(Icons.note_add_rounded),
            onPressed: () => _add(isFolder: false),
            child: const Text('Ghi chú'),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.create_new_folder_rounded),
            onPressed: () => _add(isFolder: true),
            child: const Text('Thư mục'),
          ),
        ],
        builder: (_, menu, __) => FloatingActionButton(
          tooltip: 'Thêm',
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          child: const Icon(Icons.add_rounded),
        ),
      );

  Widget _buildFolders() => SizedBox(
        height: 56,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final folder in _folders.keys)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(folder.title),
                  selected: folder == _folder,
                  onSelected: (_) => _goTo(folder),
                ),
              ),
          ],
        ),
      );

  Widget _buildWay() => Align(
        alignment: Alignment.centerLeft,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              for (var i = 0; i <= _way.length; i++) ...[
                if (i > 0) const Icon(Icons.chevron_right_rounded, size: 18),
                TextButton(
                  onPressed: i == _way.length ? null : () => _goTo(_folder, _way.sublist(0, i)),
                  child: Text(i == 0 ? _folder.title : _way[i - 1]),
                ),
              ],
            ],
          ),
        ),
      );

  Widget _buildEntries() {
    if (!_isReadable || _entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_isReadable ? Icons.folder_open_rounded : Icons.lock_rounded, size: 56),
            const SizedBox(height: 8),
            Text(_isReadable ? 'Thư mục trống' : 'Không đọc được thư mục này'),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async => _read(),
      child: ListView.builder(
        padding: EdgeInsets.only(bottom: 88 + MediaQuery.paddingOf(context).bottom),
        itemCount: _entries.length,
        itemBuilder: (_, index) => _buildEntry(_entries[index]),
      ),
    );
  }

  Widget _buildEntry(_Entry entry) {
    final entity = entry.entity;
    final canDelete = _folder.canEdit && !_isInUse(entity);
    return FileTile(
      key: ValueKey(entity.path),
      entity: entity,
      subtitle: switch (entity) {
        Directory() => '${entry.children} mục',
        _ => '${formatBytes(entry.stat.size)} · ${formatTime(entry.stat.modified)}',
      },
      onTap: switch (entity) {
        Directory() => () => _goTo(_folder, [..._way, p.basename(entity.path)]),
        File() => () => openFile(context, entity),
        _ => null,
      },
      trailing: entity is File || canDelete
          ? Builder(
              builder: (context) => PopupMenuButton<VoidCallback>(
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  if (entity is File) ...[
                    PopupMenuItem(
                      value: () => openElsewhere(this.context, entity),
                      child: const Text('Mở bằng app khác'),
                    ),
                    PopupMenuItem(
                      value: () => shareFile(context, entity),
                      child: const Text('Chia sẻ'),
                    ),
                  ],
                  if (canDelete)
                    PopupMenuItem(value: () => _delete(entry), child: const Text('Xoá')),
                ],
              ),
            )
          : null,
    );
  }
}

/// Asks for a name that can be used in the current folder.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.taken, required this.extension});

  final String title;
  final Set<String> taken;
  final String extension;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();

  String get _full {
    final name = _name.text.trim();
    return name.endsWith(widget.extension) ? name : '$name${widget.extension}';
  }

  /// What is wrong with the name, or null.
  String? get _problem {
    final name = _name.text.trim();
    if (name.isEmpty) return 'Nhập tên';
    if (name.startsWith('.') || name.contains(RegExp(r'[/\\:*?"<>|]'))) {
      return 'Tên có ký tự không dùng được';
    }
    if (widget.taken.contains(_full)) return 'Tên này đã có';
    return null;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_problem == null) Navigator.pop(context, _full);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Tên',
            suffixText: widget.extension,
            errorText: _name.text.isEmpty ? null : _problem,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Huỷ')),
          FilledButton(onPressed: _problem == null ? _submit : null, child: const Text('Tạo')),
        ],
      );
}
