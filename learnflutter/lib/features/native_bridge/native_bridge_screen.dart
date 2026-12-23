import 'dart:io' show pid;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/features/native_bridge/libc.dart';

/// The three ways to native code that the MethodChannel demos do not cover: a stream of events
/// (EventChannel), a native view (Platform View) and direct calls into C (FFI).
class NativeBridgeScreen extends StatefulWidget {
  const NativeBridgeScreen({super.key});

  static const battery = EventChannel('learnflutter/battery');

  @override
  State<NativeBridgeScreen> createState() => _NativeBridgeScreenState();
}

class _NativeBridgeScreenState extends State<NativeBridgeScreen> {
  final _battery = NativeBridgeScreen.battery.receiveBroadcastStream();
  List<int> _numbers = _random();

  static List<int> _random() => List.generate(10, (_) => Random().nextInt(100));

  Widget _nativeButton() {
    const type = 'learnflutter/native_button';
    const params = {'label': 'Nút native, đã bấm'};
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => const AndroidView(
          viewType: type,
          creationParams: params,
          creationParamsCodec: StandardMessageCodec(),
        ),
      TargetPlatform.iOS => const UiKitView(
          viewType: type,
          creationParams: params,
          creationParamsCodec: StandardMessageCodec(),
        ),
      _ => const Text('Chỉ có trên Android và iOS'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('Cầu nối native')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('EventChannel: pin', style: title),
          StreamBuilder<dynamic>(
            stream: _battery,
            builder: (_, snapshot) {
              if (snapshot.hasError) return Text('Lỗi: ${snapshot.error}');
              final state = snapshot.data as Map?;
              if (state == null) return const Text('Đang chờ…');
              final isCharging = state['isCharging'] == true;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(isCharging ? Icons.battery_charging_full : Icons.battery_std),
                title: Text(state['percent'] == -1 ? 'Không rõ' : '${state['percent']}%'),
                subtitle: Text(isCharging ? 'Đang sạc' : 'Không sạc. Cắm sạc để thấy đổi ngay.'),
              );
            },
          ),
          const Divider(height: 32),
          Text('Platform View: nút của hệ điều hành', style: title),
          const SizedBox(height: 8),
          SizedBox(height: 56, child: _nativeButton()),
          const Divider(height: 32),
          Text('FFI: gọi thẳng hàm C', style: title),
          const SizedBox(height: 8),
          Text('getpid() = ${Libc.getpid()}, Dart pid = $pid'),
          Text('Gốc: ${_numbers.join(', ')}'),
          Text('qsort(): ${Libc.sorted(_numbers).join(', ')}'),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _numbers = _random()),
              child: const Text('Số khác'),
            ),
          ),
        ],
      ),
    );
  }
}
