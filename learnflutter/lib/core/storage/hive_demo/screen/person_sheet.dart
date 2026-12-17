import 'package:flutter/material.dart';
import 'package:learnflutter/core/storage/hive_demo/model/person.dart';

/// Asks for a new person, or for changes to [person]. Returns null when it is closed.
Future<Person?> showPersonSheet(BuildContext context, [Person? person]) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PersonSheet(person: person),
    );

class _PersonSheet extends StatefulWidget {
  const _PersonSheet({this.person});

  final Person? person;

  @override
  State<_PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends State<_PersonSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.person?.name);
  late final _country = TextEditingController(text: widget.person?.country);

  @override
  void dispose() {
    _name.dispose();
    _country.dispose();
    super.dispose();
  }

  static String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Không được để trống' : null;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, Person(name: _name.text.trim(), country: _country.text.trim()));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.person == null ? 'Thêm người' : 'Sửa thông tin',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Tên'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _country,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Quê quán'),
                  validator: _required,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 20),
                FilledButton(onPressed: _submit, child: const Text('Lưu')),
              ],
            ),
          ),
        ),
      );
}
