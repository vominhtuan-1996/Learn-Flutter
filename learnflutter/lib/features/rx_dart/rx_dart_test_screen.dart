import 'package:flutter/material.dart';
import 'package:rxdart/rxdart.dart';

/// Two sources and what the usual operators make of them.
class RxDartScreen extends StatefulWidget {
  const RxDartScreen({super.key});

  @override
  State<RxDartScreen> createState() => _RxDartScreenState();
}

class _RxDartScreenState extends State<RxDartScreen> {
  final _numbers = BehaviorSubject.seeded(0);
  final _letters = BehaviorSubject.seeded('A');

  // Made once: a stream made in build() would start over on every rebuild.
  late final _results = <(String, String, Stream<Object?>)>[
    (
      'combineLatest',
      'Giá trị mới nhất của cả hai, mỗi khi một bên đổi',
      Rx.combineLatest2(_numbers, _letters, (n, l) => '$l$n'),
    ),
    (
      'zip',
      'Ghép theo cặp: phải bấm cả hai',
      Rx.zip2(_numbers, _letters, (n, l) => '$l$n'),
    ),
    (
      'merge',
      'Cái nào tới thì phát cái đó',
      Rx.merge<Object>([_numbers, _letters]),
    ),
    (
      'debounceTime',
      'Số, khi đã ngừng bấm 600 ms',
      _numbers.debounceTime(const Duration(milliseconds: 600)),
    ),
    (
      'scan',
      'Cộng dồn các số',
      _numbers.scan<int>((sum, n, _) => sum + n, 0),
    ),
  ];

  @override
  void dispose() {
    _numbers.close();
    _letters.close();
    super.dispose();
  }

  void _nextLetter() {
    final code = _letters.value.codeUnitAt(0);
    _letters.add(String.fromCharCode(code == 0x5A ? 0x41 : code + 1));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('RxDart')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => _numbers.add(_numbers.value + 1),
                  child: const Text('Phát số'),
                ),
                OutlinedButton(onPressed: _nextLetter, child: const Text('Phát chữ')),
              ],
            ),
            const SizedBox(height: 8),
            for (final (name, about, stream) in _results)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(name),
                subtitle: Text(about),
                trailing: StreamBuilder(
                  stream: stream,
                  builder: (context, snapshot) => Text(
                    '${snapshot.data ?? '–'}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
          ],
        ),
      );
}
