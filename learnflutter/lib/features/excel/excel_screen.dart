import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:learnflutter/features/excel/sheet_data.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// A small spreadsheet: opens .xlsx files, works out formulas while typing, and saves.
class ExcelScreen extends StatefulWidget {
  const ExcelScreen({super.key, this.file});

  /// Opened at the start. Without it there is an example.
  final File? file;

  @override
  State<ExcelScreen> createState() => _ExcelScreenState();
}

class _ExcelScreenState extends State<ExcelScreen> {
  static const double _rowHeight = 44;
  static const double _columnWidth = 116;
  static const double _numberWidth = 44;

  final _sideways = ScrollController();
  final _input = TextEditingController();
  final _inputFocus = FocusNode();

  SheetData? _sheet;
  String _name = 'Hoá đơn mẫu.xlsx';
  (int, int) _selected = (0, 0);

  @override
  void initState() {
    super.initState();
    final file = widget.file;
    file == null ? _show(SheetData.sample(), _name) : _open(file);
  }

  @override
  void dispose() {
    _sideways.dispose();
    _input.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  void _show(SheetData sheet, String name) {
    _sheet = sheet;
    _name = name;
    _selected = (0, 0);
    _input.text = sheet.textAt(0, 0);
  }

  Future<void> _open(File file) async {
    SheetData? sheet;
    try {
      sheet = SheetData.decode(await file.readAsBytes());
    } on Object {
      // The package throws errors of many kinds for files it cannot read.
    }
    if (!mounted) return;
    if (sheet != null) return setState(() => _show(sheet!, p.basename(file.path)));
    setState(() => _sheet ??= SheetData());
    _say('Không đọc được ${p.basename(file.path)}');
  }

  Future<void> _pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
    );
    final path = result?.files.single.path;
    if (path != null) await _open(File(path));
  }

  Future<void> _share(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    final file = File(p.join((await getTemporaryDirectory()).path, _name));
    await file.writeAsBytes(_sheet!.encode());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], sharePositionOrigin: origin),
    );
  }

  void _select(int row, int column) => setState(() {
        _selected = (row, column);
        _input.text = _sheet!.textAt(row, column);
      });

  /// Keeps what has been typed and goes one cell down.
  void _submit() {
    final (row, column) = _selected;
    _select(row + 1, column);
    _inputFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final sheet = _sheet;
    return Scaffold(
      appBar: AppBar(
        title: Text(_name),
        actions: [
          IconButton(
            tooltip: 'Mở file Excel',
            onPressed: _pick,
            icon: const Icon(Icons.folder_open_rounded),
          ),
          Builder(
            builder: (context) => IconButton(
              tooltip: 'Xuất và chia sẻ',
              onPressed: sheet == null ? null : () => _share(context),
              icon: const Icon(Icons.ios_share_rounded),
            ),
          ),
        ],
      ),
      body: sheet == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  _buildInput(sheet),
                  Expanded(child: _buildGrid(sheet)),
                ],
              ),
            ),
    );
  }

  Widget _buildInput(SheetData sheet) {
    final (row, column) = _selected;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: TextField(
        controller: _input,
        focusNode: _inputFocus,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          isDense: true,
          border: const OutlineInputBorder(),
          prefixText: '${SheetData.columnName(column)}${row + 1}   ',
          hintText: 'Nhập số, chữ hoặc =SUM(B2:B4)',
        ),
        onChanged: (text) => setState(() => sheet.setText(row, column, text)),
        onEditingComplete: _submit,
      ),
    );
  }

  Widget _buildGrid(SheetData sheet) {
    // Some room to type more.
    final rows = math.max(sheet.rows, _selected.$1 + 1) + 5;
    final columns = math.max(sheet.columns, _selected.$2 + 1) + 2;
    final head = Theme.of(context).colorScheme.surfaceContainerHighest;
    return LayoutBuilder(
      builder: (_, constraints) => Scrollbar(
        controller: _sideways,
        child: SingleChildScrollView(
          controller: _sideways,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: math.max(constraints.maxWidth, _numberWidth + columns * _columnWidth),
            child: Column(
              children: [
                Row(
                  children: [
                    _Box(width: _numberWidth, color: head, text: ''),
                    for (var column = 0; column < columns; column++)
                      _Box(width: _columnWidth, color: head, text: SheetData.columnName(column)),
                  ],
                ),
                Expanded(
                  child: ListView.builder(
                    itemExtent: _rowHeight,
                    itemCount: rows,
                    itemBuilder: (_, row) => Row(
                      children: [
                        _Box(width: _numberWidth, color: head, text: '${row + 1}'),
                        for (var column = 0; column < columns; column++)
                          _buildCell(sheet, row, column),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCell(SheetData sheet, int row, int column) {
    final text = sheet.displayAt(row, column);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _select(row, column);
        _inputFocus.requestFocus();
      },
      child: _Box(
        width: _columnWidth,
        text: text,
        alignment: double.tryParse(text) == null ? Alignment.centerLeft : Alignment.centerRight,
        isFormula: sheet.textAt(row, column).startsWith('='),
        isSelected: _selected == (row, column),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.width,
    required this.text,
    this.color,
    this.alignment = Alignment.center,
    this.isFormula = false,
    this.isSelected = false,
  });

  final double width;
  final String text;
  final Color? color;
  final Alignment alignment;
  final bool isFormula;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: _ExcelScreenState._rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(
          color: isSelected ? colors.primary : colors.outlineVariant,
          width: isSelected ? 2 : 0.5,
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: text.startsWith('#')
            ? TextStyle(color: colors.error)
            : isFormula
                ? TextStyle(color: colors.primary, fontWeight: FontWeight.w600)
                : null,
      ),
    );
  }
}
