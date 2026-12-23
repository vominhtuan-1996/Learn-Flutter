import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

abstract interface class ProductRepository {
  Future<List<String>> search(String query);
}

sealed class ProductSearchEvent {
  const ProductSearchEvent();
}

class QueryChanged extends ProductSearchEvent {
  const QueryChanged(this.query);

  final String query;
}

class SearchRetried extends ProductSearchEvent {
  const SearchRetried();
}

enum SearchStatus { idle, loading, done, failed }

class ProductSearchState extends Equatable {
  const ProductSearchState({
    this.query = '',
    this.status = SearchStatus.idle,
    this.results = const [],
  });

  final String query;
  final SearchStatus status;
  final List<String> results;

  @override
  List<Object?> get props => [query, status, results];
}

/// Waits until typing pauses, and drops the running search when a new one starts. This is what
/// events give over the methods of a Cubit: they are a stream that can be shaped.
class ProductSearchBloc extends Bloc<ProductSearchEvent, ProductSearchState> {
  ProductSearchBloc(this._repository) : super(const ProductSearchState()) {
    on<ProductSearchEvent>(
      (event, emit) async {
        final query = switch (event) {
          QueryChanged(:final query) => query.trim(),
          SearchRetried() => state.query,
        };
        if (query.isEmpty) return emit(const ProductSearchState());
        emit(ProductSearchState(query: query, status: SearchStatus.loading));
        try {
          final results = await _repository.search(query);
          emit(ProductSearchState(query: query, status: SearchStatus.done, results: results));
        } catch (_) {
          emit(ProductSearchState(query: query, status: SearchStatus.failed));
        }
      },
      transformer: (events, mapper) =>
          events.debounceTime(const Duration(milliseconds: 300)).switchMap(mapper),
    );
  }

  final ProductRepository _repository;
}
