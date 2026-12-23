import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:learnflutter/features/product_search/product_search_bloc.dart';

class FakeProductRepository implements ProductRepository {
  static const _products = [
    'Áo khoác', 'Áo thun', 'Balo', 'Bàn phím', 'Chuột', 'Đồng hồ', 'Giày chạy bộ', //
    'Kính râm', 'Loa', 'Màn hình', 'Nón', 'Ốp lưng', 'Sạc dự phòng', 'Tai nghe', 'Túi xách',
  ];

  @override
  Future<List<String>> search(String query) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (query == 'lỗi') throw Exception('offline');
    return [
      for (final product in _products)
        if (product.toLowerCase().contains(query.toLowerCase())) product,
    ];
  }
}

/// Bloc with events, put together by get_it. Its own container, so the demo leaves nothing behind
/// in the app; an app would fill `GetIt.instance` once in main().
class ProductSearchScreen extends StatefulWidget {
  const ProductSearchScreen({super.key});

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {
  final _di = GetIt.asNewInstance()
    ..registerLazySingleton<ProductRepository>(FakeProductRepository.new);

  @override
  void initState() {
    super.initState();
    _di.registerFactory(() => ProductSearchBloc(_di()));
  }

  @override
  void dispose() {
    _di.reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => _di<ProductSearchBloc>(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Bloc + get_it')),
          body: Builder(
            builder: (context) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Tìm sản phẩm',
                      helperText: 'Gõ "lỗi" để thử lỗi mạng',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (query) => context.read<ProductSearchBloc>().add(QueryChanged(query)),
                  ),
                ),
                Expanded(
                  child: BlocBuilder<ProductSearchBloc, ProductSearchState>(
                    builder: (context, state) => switch (state.status) {
                      SearchStatus.idle => const Center(child: Text('Nhập tên để tìm')),
                      SearchStatus.loading => const Center(child: CircularProgressIndicator()),
                      SearchStatus.failed => Center(
                          child: FilledButton(
                            onPressed: () =>
                                context.read<ProductSearchBloc>().add(const SearchRetried()),
                            child: const Text('Lỗi mạng, thử lại'),
                          ),
                        ),
                      SearchStatus.done when state.results.isEmpty =>
                        Center(child: Text('Không có "${state.query}"')),
                      SearchStatus.done => ListView(
                          children: [
                            for (final product in state.results) ListTile(title: Text(product)),
                          ],
                        ),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
