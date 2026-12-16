import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:learnflutter/core/engines/engine_dialog/engine_dialog.dart';
import 'package:learnflutter/features/tile_puzzle/tile_puzzle_logic.dart';
import 'package:learnflutter/features/tile_puzzle/tile_puzzle_pictures.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Picture puzzle: the picture is cut into N×N squares and shuffled;
/// drag one square onto another to swap them until the picture is whole.
class TilePuzzleScreen extends StatefulWidget {
  const TilePuzzleScreen({super.key, this.random});

  /// Injected in tests for a predictable shuffle.
  final Random? random;

  @override
  State<TilePuzzleScreen> createState() => TilePuzzleScreenState();
}

class TilePuzzleScreenState extends State<TilePuzzleScreen> {
  late final Random _random = widget.random ?? Random();
  int _size = 3;
  PuzzlePicture _picture = PuzzlePicture.sunset;
  File? _photo;
  late List<int> _order;
  int _moves = 0;
  int _hints = 0;
  int _seconds = 0;
  Timer? _timer;
  bool _solved = false;
  bool _showNumbers = false;
  bool _lockCorrect = true;
  bool _peeking = false;
  int? _best;

  @visibleForTesting
  List<int> get order => _order;

  String get _bestKey => 'tile_puzzle_best_$_size';

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _newGame() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _order = shuffledOrder(_size * _size, _random);
      _moves = 0;
      _hints = 0;
      _seconds = 0;
      _solved = false;
    });
    _loadBest();
  }

  Future<void> _loadBest() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _best = prefs.getInt(_bestKey));
  }

  void _swap(int from, int to, {bool hint = false}) {
    if (_solved || from == to) return;
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
    HapticFeedback.mediumImpact();
    setState(() {
      _order = swapPositions(_order, from, to);
      hint ? _hints++ : _moves++;
    });
    if (isSolved(_order)) _win();
  }

  void _hint() {
    final move = hintMove(_order);
    if (move != null) _swap(move.$1, move.$2, hint: true);
  }

  Future<void> _win() async {
    _timer?.cancel();
    HapticFeedback.heavyImpact();
    setState(() => _solved = true);

    final total = _moves + _hints;
    final prefs = await SharedPreferences.getInstance();
    final best = prefs.getInt(_bestKey);
    final record = best == null || total < best;
    if (record) await prefs.setInt(_bestKey, total);
    if (!mounted) return;
    setState(() => _best = record ? total : best);

    // Let the seams close before the dialog covers the picture.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    AppDialogEngine.showSuccess(
      context,
      title: record ? 'Kỷ lục mới! 🏆' : 'Hoàn thành! 🎉',
      message: '$_size×$_size · $_moves nước'
          '${_hints > 0 ? ' + $_hints gợi ý' : ''} · ${_clock(_seconds)}',
      confirmText: 'Chơi lại',
      onConfirm: _newGame,
    );
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1200);
    if (file == null) return;
    setState(() => _photo = File(file.path));
    _newGame();
  }

  static String _clock(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ghép tranh'),
        actions: [
          IconButton(
              tooltip: 'Gợi ý',
              icon: const Icon(Icons.lightbulb_outline),
              onPressed: _solved ? null : _hint),
          IconButton(
              tooltip: 'Ván mới',
              icon: const Icon(Icons.shuffle),
              onPressed: _newGame),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final board = min(constraints.maxWidth - 32, 440.0);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _stats(scheme),
              const SizedBox(height: 12),
              Center(
                  child: SizedBox.square(
                      dimension: board, child: _board(board, scheme))),
              const SizedBox(height: 12),
              _peekButton(),
              const SizedBox(height: 16),
              _settings(),
            ],
          );
        },
      ),
    );
  }

  Widget _stats(ColorScheme scheme) {
    Widget stat(String label, String value) => Expanded(
          child: Column(children: [
            Text(value, style: Theme.of(context).textTheme.titleLarge),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ]),
        );
    return Row(children: [
      stat('Nước đi', '$_moves'),
      stat('Thời gian', _clock(_seconds)),
      stat('Đúng chỗ', '${correctCount(_order)}/${_order.length}'),
      stat('Kỷ lục', _best?.toString() ?? '—'),
    ]);
  }

  /// The whole picture at board size; pieces crop windows out of it.
  Widget _fullPicture(double board) => SizedBox.square(
        dimension: board,
        child: _photo != null
            ? Image.file(_photo!, fit: BoxFit.cover)
            : CustomPaint(painter: _picture.painter),
      );

  Widget _piece(int id, double board, {bool showNumber = false}) {
    final col = id % _size, row = id ~/ _size;
    final step = 2 / (_size - 1);
    return Stack(fit: StackFit.expand, children: [
      ClipRect(
        child: OverflowBox(
          maxWidth: board,
          maxHeight: board,
          alignment: Alignment(-1 + col * step, -1 + row * step),
          child: _fullPicture(board),
        ),
      ),
      if (showNumber)
        Align(
          alignment: Alignment.topLeft,
          child: Container(
            margin: const EdgeInsets.all(3),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
                color: Colors.black54, borderRadius: BorderRadius.circular(6)),
            child: Text('${id + 1}',
                style: const TextStyle(color: Colors.white, fontSize: 11)),
          ),
        ),
    ]);
  }

  Widget _board(double board, ColorScheme scheme) {
    if (_peeking) {
      return ClipRRect(
          borderRadius: BorderRadius.circular(12), child: _fullPicture(board));
    }
    final tile = board / _size;
    final gap = _solved ? 0.0 : 1.5;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(children: [
        for (var p = 0; p < _order.length; p++)
          Positioned(
            left: (p % _size) * tile,
            top: (p ~/ _size) * tile,
            width: tile,
            height: tile,
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.all(gap),
              child: _cell(p, board, tile, scheme),
            ),
          ),
      ]),
    );
  }

  Widget _cell(int position, double board, double tile, ColorScheme scheme) {
    final id = _order[position];
    final locked = _solved || (_lockCorrect && id == position);
    final piece = _piece(id, board, showNumber: _showNumbers && !_solved);

    final target = DragTarget<int>(
      onWillAcceptWithDetails: (d) => !locked && d.data != position,
      onAcceptWithDetails: (d) => _swap(d.data, position),
      builder: (context, candidates, _) => AnimatedContainer(
        key: ValueKey('cell-$position'),
        duration: const Duration(milliseconds: 120),
        foregroundDecoration: BoxDecoration(
          border: candidates.isNotEmpty
              ? Border.all(color: scheme.primary, width: 3)
              : null,
          color: candidates.isNotEmpty ? Colors.white24 : null,
        ),
        child: piece,
      ),
    );
    if (locked) return target;

    return Draggable<int>(
      data: position,
      onDragStarted: HapticFeedback.selectionClick,
      feedback: Material(
        color: Colors.transparent,
        elevation: 8,
        child:
            SizedBox.square(dimension: tile * 1.08, child: _piece(id, board)),
      ),
      childWhenDragging: Container(color: scheme.surfaceContainerHighest),
      child: target,
    );
  }

  Widget _peekButton() => Center(
        child: GestureDetector(
          onTapDown: (_) => setState(() => _peeking = true),
          onTapUp: (_) => setState(() => _peeking = false),
          onTapCancel: () => setState(() => _peeking = false),
          child: const Chip(
              avatar: Icon(Icons.visibility_outlined),
              label: Text('Nhấn giữ để xem tranh gốc')),
        ),
      );

  Widget _settings() => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Độ khó'),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 3, label: Text('3×3')),
                  ButtonSegment(value: 4, label: Text('4×4')),
                  ButtonSegment(value: 5, label: Text('5×5')),
                ],
                selected: {_size},
                onSelectionChanged: (s) {
                  _size = s.first;
                  _newGame();
                },
              ),
              const SizedBox(height: 12),
              const Text('Tranh'),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final pic in PuzzlePicture.values)
                  ChoiceChip(
                    label: Text(pic.label),
                    selected: _photo == null && _picture == pic,
                    onSelected: (_) {
                      setState(() {
                        _picture = pic;
                        _photo = null;
                      });
                      _newGame();
                    },
                  ),
                ChoiceChip(
                  avatar: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Ảnh của bạn'),
                  selected: _photo != null,
                  onSelected: (_) => _pickPhoto(),
                ),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hiện số thứ tự'),
                value: _showNumbers,
                onChanged: (v) => setState(() => _showNumbers = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Khoá ô đã đúng chỗ'),
                value: _lockCorrect,
                onChanged: (v) => setState(() => _lockCorrect = v),
              ),
            ],
          ),
        ),
      );
}
