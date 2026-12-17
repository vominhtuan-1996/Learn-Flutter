import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:learnflutter/core/storage/hive_demo/model/person.dart';
import 'package:learnflutter/core/storage/hive_demo/screen/person_sheet.dart';

/// People kept in a Hive box. They are still there after the app has been closed.
class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key, this.box});

  /// By default the box that is opened when the app starts.
  final Box<dynamic>? box;

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  late final Box<dynamic> _box = widget.box ?? Hive.box<dynamic>('peopleBox');
  String _query = '';

  Future<void> _add() async {
    final person = await showPersonSheet(context);
    if (person != null) await _box.add(person);
  }

  Future<void> _edit(dynamic key, Person person) async {
    final changed = await showPersonSheet(context, person);
    if (changed != null) await _box.put(key, changed);
  }

  void _delete(dynamic key, Person person) {
    _box.delete(key);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã xoá ${person.name}'),
          // The old key puts it back where it was.
          action: SnackBarAction(label: 'Hoàn tác', onPressed: () => _box.put(key, person)),
        ),
      );
  }

  bool _matches(Person person) =>
      '${person.name} ${person.country}'.toLowerCase().contains(_query.trim().toLowerCase());

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Hive Demo')),
        floatingActionButton: FloatingActionButton(
          tooltip: 'Thêm người',
          onPressed: _add,
          child: const Icon(Icons.person_add_rounded),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                onChanged: (query) => setState(() => _query = query),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Tìm tên hoặc quê quán',
                ),
              ),
            ),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: _box.listenable(),
                builder: (_, box, __) {
                  final people = [
                    for (final key in box.keys)
                      if (box.get(key) case final Person person when _matches(person))
                        (key, person),
                  ];
                  if (people.isEmpty) {
                    return Center(
                      child: Text(
                        box.isEmpty ? 'Chưa có ai. Bấm nút thêm ở góc dưới.' : 'Không tìm thấy',
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: EdgeInsets.only(bottom: 88 + MediaQuery.paddingOf(context).bottom),
                    itemCount: people.length,
                    itemBuilder: (_, index) => _buildPerson(people[index].$1, people[index].$2),
                  );
                },
              ),
            ),
          ],
        ),
      );

  Widget _buildPerson(dynamic key, Person person) {
    final colors = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey(key),
      direction: DismissDirection.endToStart,
      background: Container(
        color: colors.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete_rounded, color: colors.onErrorContainer),
      ),
      onDismissed: (_) => _delete(key, person),
      child: ListTile(
        leading: CircleAvatar(child: Text(person.name.characters.first.toUpperCase())),
        title: Text(person.name),
        subtitle: Text(person.country),
        trailing: IconButton(
          tooltip: 'Xoá',
          onPressed: () => _delete(key, person),
          icon: const Icon(Icons.delete_outline_rounded),
        ),
        onTap: () => _edit(key, person),
      ),
    );
  }
}
