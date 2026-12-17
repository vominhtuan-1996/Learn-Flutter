import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:learnflutter/core/cubit/base_cubit.dart';
import 'package:learnflutter/shared/widgets/inputs/search_bar/state/search_bar_state.dart';

typedef SuggestionsFetcher = Future<List<dynamic>> Function(String query);

/// Debounces queries and drops answers that arrive after a newer query.
class SearchCubit extends BaseCubit<SearchState> {
  SearchCubit({this.debounce = const Duration(milliseconds: 300)}) : super(SearchInitial());

  final Duration debounce;

  Timer? _timer;

  /// Number of the latest query. Answers to older ones are stale.
  int _latest = 0;

  void fetchSuggestions(String query, SuggestionsFetcher getSuggestions) {
    if (query.trim().isEmpty) {
      clearSuggestions();
      return;
    }
    _timer?.cancel();
    final id = ++_latest;
    if (state is! SearchLoading) emit(SearchLoading());
    _timer = Timer(debounce, () => _fetch(id, query.trim(), getSuggestions));
  }

  void clearSuggestions() {
    _timer?.cancel();
    _latest++;
    if (state is! SearchInitial) emit(SearchInitial());
  }

  Future<void> _fetch(int id, String query, SuggestionsFetcher getSuggestions) async {
    try {
      final suggestions = await getSuggestions(query);
      if (_isCurrent(id)) emit(SearchLoaded(suggestions));
    } catch (error) {
      debugPrint('Search failed: $error');
      if (_isCurrent(id)) emit(SearchError('Không tải được gợi ý'));
    }
  }

  bool _isCurrent(int id) => id == _latest && !isClosed;

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
