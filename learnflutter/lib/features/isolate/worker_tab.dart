import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:learnflutter/features/isolate/pi_worker_cubit.dart';

/// A worker that runs until it is stopped, and can be paused or crash on its own.
class WorkerTab extends StatefulWidget {
  const WorkerTab({super.key});

  @override
  State<WorkerTab> createState() => _WorkerTabState();
}

class _WorkerTabState extends State<WorkerTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocProvider(
      create: (_) => PiWorkerCubit(),
      child: BlocBuilder<PiWorkerCubit, PiState>(builder: _body),
    );
  }

  Widget _body(BuildContext context, PiState state) {
    final cubit = context.read<PiWorkerCubit>();
    final texts = Theme.of(context).textTheme;
    final isAlive = state.status == PiStatus.running || state.status == PiStatus.paused;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Isolate tính số π bằng cách ném điểm ngẫu nhiên, gửi kết quả 10 lần mỗi giây.'),
        const SizedBox(height: 24),
        Text(
          state.pi?.toStringAsFixed(6) ?? '–',
          textAlign: TextAlign.center,
          style: texts.displaySmall,
        ),
        Text(
          '${(state.samples / 1000000).toStringAsFixed(1)} triệu điểm',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          switch (state.status) {
            PiStatus.idle => 'Chưa chạy',
            PiStatus.running => 'Đang chạy, đổi tab vẫn chạy tiếp',
            PiStatus.paused => 'Tạm dừng',
            PiStatus.failed => 'Isolate đã chết, app vẫn sống: ${state.error}',
          },
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!isAlive)
              FilledButton.icon(
                onPressed: cubit.start,
                icon: const Icon(Icons.play_arrow),
                label: Text(state.status == PiStatus.failed ? 'Chạy lại' : 'Bắt đầu'),
              ),
            if (state.status == PiStatus.running)
              FilledButton.icon(
                onPressed: cubit.pause,
                icon: const Icon(Icons.pause),
                label: const Text('Tạm dừng'),
              ),
            if (state.status == PiStatus.paused)
              FilledButton.icon(
                onPressed: cubit.resume,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Tiếp tục'),
              ),
            if (isAlive) ...[
              OutlinedButton(onPressed: cubit.stop, child: const Text('Kết thúc')),
              OutlinedButton(onPressed: cubit.fail, child: const Text('Gây lỗi')),
            ],
          ],
        ),
      ],
    );
  }
}
