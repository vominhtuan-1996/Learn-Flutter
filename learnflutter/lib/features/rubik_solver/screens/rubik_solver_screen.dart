import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/rubik_solver_cubit.dart';
import '../cubit/rubik_solver_state.dart';
import '../domain/cube.dart';
import '../domain/lbl_solver.dart';
import '../widgets/cube_3d.dart';
import '../widgets/cube_net.dart';
import '../widgets/scan_view.dart';

/// Chụp 6 mặt Rubik → ghép thành ma trận 54 ô → kiểm tra → giải theo tầng, hướng dẫn bằng khối 3D.
class RubikSolverScreen extends StatelessWidget {
  const RubikSolverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RubikSolverCubit(),
      child: BlocBuilder<RubikSolverCubit, RubikSolverState>(
        builder: (context, state) {
          final cubit = context.read<RubikSolverCubit>();
          return Scaffold(
            appBar: AppBar(
              title: const Text('Rubik Solver'),
              leading:
                  state.phase == SolverPhase.scanning && state.step == 0 ? null : BackButton(onPressed: cubit.back),
              actions: [
                if (state.phase != SolverPhase.scanning || state.step > 0)
                  IconButton(tooltip: 'Quét lại từ đầu', onPressed: cubit.restart, icon: const Icon(Icons.restart_alt)),
              ],
            ),
            body: SafeArea(
              child: switch (state.phase) {
                SolverPhase.scanning => ScanView(
                    key: const ValueKey('scan'),
                    step: state.step,
                    onCapture: cubit.captureFace,
                    capturedCenters: [
                      for (var f = 0; f < 6; f++)
                        if (state.samples[f] != null) (state.samples[f]![4], state.faceColors[f]),
                    ],
                  ),
                SolverPhase.review => _Review(state: state, cubit: cubit),
                SolverPhase.solution => _Solution(
                    initial: state.facelets,
                    colors: state.faceColors,
                    stages: state.stages,
                  ),
              },
            ),
          );
        },
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.state, required this.cubit});
  final RubikSolverState state;
  final RubikSolverCubit cubit;

  @override
  Widget build(BuildContext context) {
    final v = state.validation;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text('Kiểm tra màu đã nhận',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Chạm vào ô bị sai để đổi sang màu kế tiếp. Ô tâm (có khoá) cố định.',
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          _FlatFacesRow(flats: state.flatFaces),
          const SizedBox(height: 12),
          Expanded(
            child: Center(
              child: CubeNet(
                  facelets: state.facelets,
                  colors: state.faceColors,
                  suspects: v.suspectFacelets,
                  onTap: cubit.cycleColor),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: v.ok ? scheme.primaryContainer : scheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              Icon(v.ok ? Icons.check_circle : Icons.error_outline, color: v.ok ? scheme.primary : scheme.error),
              const SizedBox(width: 10),
              Expanded(child: Text(state.error ?? (v.ok ? 'Khối hợp lệ — sẵn sàng giải' : v.error!.message))),
            ]),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: v.ok ? cubit.solve : null,
              icon: const Icon(Icons.auto_fix_high),
              label: const Text('Giải'),
            ),
          ),
        ],
      ),
    );
  }
}

/// 6 mặt phẳng đã nắn bằng OpenCV, theo thứ tự U R F D L B.
class _FlatFacesRow extends StatelessWidget {
  const _FlatFacesRow({required this.flats});
  final List<Uint8List?> flats;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 6; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: flats[i] == null
                    ? const SizedBox(width: 48, height: 48)
                    : Image.memory(flats[i]!, width: 48, height: 48, gaplessPlayback: true),
              ),
              const SizedBox(height: 2),
              Text(Face.values[i].name, style: Theme.of(context).textTheme.labelSmall),
            ]),
          ),
      ],
    );
  }
}

const _faceVi = {
  Face.U: 'Trên',
  Face.R: 'Phải',
  Face.F: 'Trước',
  Face.D: 'Dưới',
  Face.L: 'Trái',
  Face.B: 'Sau',
};

String describeMove(Move m) => switch (m.turns) {
      1 => 'Xoay mặt ${_faceVi[m.face]} 90° theo chiều kim đồng hồ',
      2 => 'Xoay mặt ${_faceVi[m.face]} 180°',
      _ => 'Xoay mặt ${_faceVi[m.face]} 90° ngược chiều kim đồng hồ',
    };

/// Phát lời giải từng nước: khối 3D xoay lớp tương ứng, kèm tên giai đoạn và gợi ý.
class _Solution extends StatefulWidget {
  const _Solution({required this.initial, required this.colors, required this.stages});
  final List<int> initial;
  final List<Color> colors;
  final List<SolveStage> stages;

  @override
  State<_Solution> createState() => _SolutionState();
}

class _SolutionState extends State<_Solution> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  late final List<Move> _moves = [for (final s in widget.stages) ...s.moves];
  late final List<int> _stageOf = [
    for (var i = 0; i < widget.stages.length; i++) ...List.filled(widget.stages[i].moves.length, i),
  ];
  late Cube _cube = Cube(widget.initial);
  int _done = 0; // số nước đã áp
  Move? _animating;
  bool _playing = false;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _anim.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _animate(Move m) async {
    setState(() => _animating = m);
    await _anim.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _cube = _cube.copy()..apply(m);
      _animating = null;
    });
    _anim.value = 0;
  }

  Future<void> _next() async {
    if (_animating != null || _done >= _moves.length) return;
    await _animate(_moves[_done]);
    if (!mounted) return;
    setState(() => _done++);
    _scrollToCurrent();
  }

  Future<void> _prev() async {
    if (_animating != null || _done == 0) return;
    setState(() => _done--);
    await _animate(_moves[_done].inverse);
    _scrollToCurrent();
  }

  Future<void> _togglePlay() async {
    setState(() => _playing = !_playing);
    while (_playing && mounted && _done < _moves.length) {
      await _next();
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    if (mounted) setState(() => _playing = false);
  }

  void _scrollToCurrent() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo((_done * 52.0 - 120).clamp(0, _scroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final finished = _done >= _moves.length;
    final current = finished ? null : _moves[_done];
    final stage = finished ? null : widget.stages[_stageOf[_done]];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(children: [
            Text(
              finished
                  ? 'Đã giải xong! 🎉'
                  : 'Giai đoạn ${_stageOf[_done] + 1}/${widget.stages.length}: ${stage!.title}',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (stage != null) ...[
              const SizedBox(height: 4),
              Text(stage.hint, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
            ],
          ]),
        ),
        Expanded(
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, _) =>
                Cube3D(facelets: _cube.f, colors: widget.colors, move: _animating, progress: _anim.value),
          ),
        ),
        Text(current?.toString() ?? '✓', style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800)),
        Text(current == null ? 'Khối đã về trạng thái giải' : describeMove(current), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text('Nước ${_done.clamp(0, _moves.length)}/${_moves.length} · kéo khối để xoay góc nhìn',
            style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: ListView.builder(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _moves.length,
            itemBuilder: (context, i) => Container(
              width: 48,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == _done
                    ? theme.colorScheme.primary
                    : i < _done
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _moves[i].toString(),
                style: TextStyle(fontWeight: FontWeight.w700, color: i == _done ? theme.colorScheme.onPrimary : null),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton.filledTonal(
                onPressed: _done == 0 ? null : _prev, icon: const Icon(Icons.skip_previous), iconSize: 30),
            const SizedBox(width: 16),
            IconButton.filled(
              onPressed: finished ? null : _togglePlay,
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
              iconSize: 38,
            ),
            const SizedBox(width: 16),
            IconButton.filledTonal(onPressed: finished ? null : _next, icon: const Icon(Icons.skip_next), iconSize: 30),
          ]),
        ),
      ],
    );
  }
}
