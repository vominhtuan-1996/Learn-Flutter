import 'package:flutter/material.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/base_loading.dart';
import 'package:learnflutter/core/services/isolate/api_service.dart';
import 'package:learnflutter/core/services/isolate/json_parse.dart';
import 'package:learnflutter/core/animation/widget/list_view_animation.dart';

class IsolateJsonParsingScreen extends StatefulWidget {
  const IsolateJsonParsingScreen({super.key});

  @override
  State<IsolateJsonParsingScreen> createState() =>
      _IsolateJsonParsingScreenState();
}

class _IsolateJsonParsingScreenState extends State<IsolateJsonParsingScreen> {
  final ApiService apiService =
      ApiService('https://jsonplaceholder.typicode.com/posts');
  late Future<List<dynamic>> _items;

  @override
  void initState() {
    super.initState();
    _items = _loadData();
  }

  /// Gọi API rồi parse JSON trong Isolate; gom các phần tử stream thành một danh sách.
  /// Gửi theo lô 20 phần tử để giảm số message, quá 10 giây thì báo lỗi timeout.
  Future<List<dynamic>> _loadData() async {
    final rawJson = await apiService.fetchDataFromApi();
    return parseJson<dynamic>(
      rawJson,
      batchSize: 20,
      timeout: const Duration(seconds: 10),
      debugName: 'posts-parser',
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    return BaseLoading(
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _items = _loadData()),
        child: const Icon(Icons.refresh),
      ),
      child: FutureBuilder<List<dynamic>>(
        future: _items,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const Center(child: Text('No items'));
          }
          return ListViewAnimated(fullData: items);
        },
      ),
    );
  }
}
