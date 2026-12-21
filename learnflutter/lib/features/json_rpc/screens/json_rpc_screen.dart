import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/json_rpc_cubit.dart';
import '../cubit/json_rpc_state.dart';
import '../repos/rpc_connection.dart';

class JsonRpcScreen extends StatelessWidget {
  const JsonRpcScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
        create: (_) => JsonRpcCubit()..init(), child: const JsonRpcView());
  }
}

class JsonRpcView extends StatelessWidget {
  const JsonRpcView({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<JsonRpcCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('JSON-RPC Peer')),
      body: SafeArea(
        child: BlocBuilder<JsonRpcCubit, JsonRpcState>(
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatusTile(state: state, onRetry: cubit.retryNow),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  children: [
                    FilledButton(
                        onPressed: cubit.add, child: const Text('add(2, 3)')),
                    FilledButton(
                        onPressed: cubit.greet,
                        child: const Text('Two-way call')),
                    FilledButton(
                        onPressed: cubit.slow, child: const Text('Timeout')),
                    FilledButton(
                        onPressed: cubit.fail,
                        child: const Text('Server error')),
                    OutlinedButton(
                        onPressed: cubit.dropConnection,
                        child: const Text('Drop connection')),
                    OutlinedButton(
                        onPressed: cubit.toggleServer,
                        child: Text(state.serverRunning
                            ? 'Stop server'
                            : 'Start server')),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: state.logs.length,
                  itemBuilder: (_, index) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(state.logs[index]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.state, required this.onRetry});

  final JsonRpcState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (state.status) {
      RpcStatus.connected => (Icons.link, Colors.green, 'Connected'),
      RpcStatus.connecting => (Icons.sync, Colors.orange, 'Connecting…'),
      RpcStatus.waitingRetry => (
          Icons.link_off,
          Colors.red,
          'Retry #${state.attempt} in ${state.retryIn!.inMilliseconds} ms'
        ),
      RpcStatus.stopped => (Icons.power_off, Colors.grey, 'Stopped'),
    };
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label),
      subtitle: Text('Server tick: ${state.tick}'),
      trailing: state.status == RpcStatus.waitingRetry
          ? TextButton(onPressed: onRetry, child: const Text('Retry now'))
          : null,
    );
  }
}
