import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:learnflutter/core/utils/extension/extension_context.dart';
import 'package:learnflutter/shared/widgets/inputs/search_bar/cubit/search_bar_cubit.dart';
import 'package:learnflutter/shared/widgets/inputs/search_bar/state/search_bar_state.dart';

/// Search bar with asynchronous suggestions. Each instance keeps its own results.
class SearchBarBuilder extends StatefulWidget {
  const SearchBarBuilder({
    super.key,
    this.searchController,
    this.builderWaiting,
    this.builderError,
    this.builderEmpty,
    required this.childBuilder,
    this.isFullScreen = false,
    this.hintSearchFocus = 'Nhập từ khoá',
    this.hintSearchUnfocus = 'Tìm kiếm',
    this.viewConstraints,
    this.onTapChildBuilder,
    this.onChanged,
    this.onSubmitted,
    required this.getSuggestions,
  });

  /// Disposed by the caller. Leave it out to let the widget manage its own.
  final SearchController? searchController;
  final WidgetBuilder? builderWaiting;
  final WidgetBuilder? builderError;
  final WidgetBuilder? builderEmpty;
  final Widget Function(BuildContext context, dynamic suggestion) childBuilder;
  final bool isFullScreen;
  final String hintSearchFocus;
  final String hintSearchUnfocus;
  final BoxConstraints? viewConstraints;

  /// Called after the view has closed, so it can navigate.
  final ValueChanged<dynamic>? onTapChildBuilder;
  final ValueChanged<String>? onChanged;

  /// Called after the view has closed, so it can navigate.
  final ValueChanged<String>? onSubmitted;
  final SuggestionsFetcher getSuggestions;

  @override
  State<SearchBarBuilder> createState() => _SearchBarBuilderState();
}

class _SearchBarBuilderState extends State<SearchBarBuilder> {
  final _cubit = SearchCubit();
  SearchController? _ownController;

  SearchController get _controller =>
      widget.searchController ?? (_ownController ??= SearchController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_clearWhenEmpty);
  }

  @override
  void didUpdateWidget(SearchBarBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchController == oldWidget.searchController) return;
    (oldWidget.searchController ?? _ownController)?.removeListener(_clearWhenEmpty);
    _controller.addListener(_clearWhenEmpty);
  }

  @override
  void dispose() {
    _controller.removeListener(_clearWhenEmpty);
    _ownController?.dispose();
    _cubit.close();
    super.dispose();
  }

  /// The view's clear button empties the controller without calling onChanged.
  void _clearWhenEmpty() {
    if (_controller.text.isEmpty) _cubit.clearSuggestions();
  }

  void _search(String query) => _cubit.fetchSuggestions(query, widget.getSuggestions);

  void _closeView(String text) {
    if (_controller.isAttached && _controller.isOpen) _controller.closeView(text);
  }

  void _select(dynamic suggestion) {
    _closeView(suggestion.toString());
    widget.onTapChildBuilder?.call(suggestion);
  }

  void _submit(String query) {
    _closeView(query);
    widget.onSubmitted?.call(query);
  }

  @override
  Widget build(BuildContext context) {
    return SearchAnchor.bar(
      searchController: _controller,
      isFullScreen: widget.isFullScreen,
      viewHintText: widget.hintSearchFocus,
      barHintText: widget.hintSearchUnfocus,
      viewConstraints: widget.viewConstraints,
      barBackgroundColor: context.searchBarTheme.backgroundColor,
      barShape: context.searchBarTheme.shape,
      onChanged: (value) {
        _search(value);
        widget.onChanged?.call(value);
      },
      // Without a handler the view stays open, so the results remain visible.
      onSubmitted: widget.onSubmitted == null ? null : _submit,
      // The view is its own route: it cannot look the cubit up through the context.
      suggestionsBuilder: (_, __) => [
        BlocBuilder<SearchCubit, SearchState>(bloc: _cubit, builder: _buildState),
      ],
    );
  }

  Widget _buildState(BuildContext context, SearchState state) => switch (state) {
        SearchLoading() => widget.builderWaiting?.call(context) ??
            const Padding(
              padding: EdgeInsets.all(24),
              child: CupertinoActivityIndicator(),
            ),
        SearchError(:final message) => widget.builderError?.call(context) ??
            ListTile(
              leading: const Icon(Icons.error_outline),
              title: Text(message),
              trailing: TextButton(
                onPressed: () => _search(_controller.text),
                child: const Text('Thử lại'),
              ),
            ),
        SearchLoaded(suggestions: []) => widget.builderEmpty?.call(context) ??
            const ListTile(
              leading: Icon(Icons.search_off),
              title: Text('Không tìm thấy kết quả'),
            ),
        SearchLoaded(:final suggestions) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final suggestion in suggestions)
                InkWell(
                  onTap: () => _select(suggestion),
                  child: widget.childBuilder(context, suggestion),
                ),
            ],
          ),
        _ => const SizedBox.shrink(),
      };
}
