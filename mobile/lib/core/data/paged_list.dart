import '../api/api_client.dart';

/// State of a list loaded one page at a time (infinite scroll).
class PagedState<T> {
  const PagedState({
    this.items = const [],
    this.nextPage = 1,
    this.hasMore = true,
    this.loading = false,
    this.error,
    this.total,
  });

  final List<T> items;
  final int nextPage;
  final bool hasMore;
  final bool loading;

  /// Last failure; the list keeps what it already has.
  final Object? error;

  /// Total rows on the server, once the first page arrived.
  final int? total;

  bool get isInitialLoad => items.isEmpty && hasMore && error == null;

  PagedState<T> copyWith({
    List<T>? items,
    int? nextPage,
    bool? hasMore,
    bool? loading,
    Object? error,
    bool clearError = false,
    int? total,
  }) => PagedState(
    items: items ?? this.items,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    total: total ?? this.total,
  );
}

/// Fetches pages of [path] and appends them. Owned by a Notifier; UI calls
/// [loadMore] near the end of the list and [refresh] on pull-to-refresh.
class PagedLoader<T> {
  PagedLoader({
    required this.api,
    required this.path,
    required this.fromJson,
    this.query = const {},
    this.pageSize = 20,
  });

  final ApiClient api;
  final String path;
  final Map<String, dynamic> query;
  final T Function(Map<String, dynamic>) fromJson;
  final int pageSize;

  Future<PagedState<T>> loadMore(PagedState<T> state) async {
    try {
      final page = await api.getPage(path, query: query, page: state.nextPage, pageSize: pageSize);
      return state.copyWith(
        items: [...state.items, ...page.results.map(fromJson)],
        nextPage: state.nextPage + 1,
        hasMore: page.hasNext,
        loading: false,
        clearError: true,
        total: page.count,
      );
    } on Object catch (e) {
      return state.copyWith(loading: false, error: e);
    }
  }
}
