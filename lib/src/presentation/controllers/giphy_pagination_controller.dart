import 'dart:async';
import 'dart:collection';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:giphy_flutter/src/core/error/giphy_exceptions.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';
import 'package:giphy_flutter/src/domain/usecases/giphy_usecases.dart';

/// The kind of content a [GiphyPaginationController] is browsing.
enum GiphyType {
  /// Animated GIFs.
  gif,

  /// Stickers, which are GIFs with transparent backgrounds.
  sticker,
}

/// Drives an infinitely-scrolling, searchable list of GIFs or stickers.
///
/// The controller owns query state, paging state, and the in-flight request. It
/// is a [ChangeNotifier], so drive UI from it with an [AnimatedBuilder] or
/// [ListenableBuilder]:
///
/// ```dart
/// final controller = GiphyPaginationController(repository: repository)
///   ..loadTrending();
///
/// ListenableBuilder(
///   listenable: controller,
///   builder: (context, _) => MyGrid(gifs: controller.gifs),
/// );
/// ```
///
/// ## Request supersession
///
/// Calls to [search], [loadTrending] and [setType] always take effect, even
/// while a request is in flight: the pending request is cancelled and its
/// result discarded. Only [loadMore] is suppressed while loading, since
/// appending the next page is meaningless until the current one arrives.
class GiphyPaginationController extends ChangeNotifier {
  /// Searches GIFs. Required to support [GiphyType.gif] with a query.
  final SearchGifsUseCase searchGifsUseCase;

  /// Fetches trending GIFs. Required to support [GiphyType.gif].
  final GetTrendingGifsUseCase getTrendingGifsUseCase;

  /// Fetches trending stickers. Required to support [GiphyType.sticker].
  final GetTrendingStickersUseCase getTrendingStickersUseCase;

  /// Searches stickers. Required to support [GiphyType.sticker].
  final SearchStickersUseCase searchStickersUseCase;

  /// Content-rating filter applied to every request.
  final GiphyRating? rating;

  /// Number of items requested per page.
  final int pageSize;

  GiphyType _type;
  List<GiphyGif> _gifs = const [];
  UnmodifiableListView<GiphyGif> _gifsView = UnmodifiableListView(const []);
  bool _isLoading = false;
  bool _hasMore = true;
  GiphyException? _error;
  String? _query;
  int _offset = 0;
  CancelToken? _cancelToken;
  bool _isDisposed = false;

  /// Monotonic counter identifying the newest request.
  ///
  /// Every load captures the value current when it started; on completion it
  /// compares against the field. A mismatch means a newer search, type switch
  /// or reset happened while the request was in flight, so its results are
  /// dropped instead of being appended to a list they no longer belong to.
  int _generation = 0;

  /// Creates a controller wired directly to a [GiphyRepository].
  ///
  /// This is the convenient path — it builds the four use cases internally, so
  /// every content type and query mode is supported.
  ///
  /// [pageSize] is clamped to GIPHY's maximum of 50.
  factory GiphyPaginationController({
    required GiphyRepository repository,
    GiphyType type = GiphyType.gif,
    GiphyRating? rating,
    int pageSize = 25,
  }) {
    return GiphyPaginationController.fromUseCases(
      searchGifsUseCase: SearchGifsUseCase(repository),
      getTrendingGifsUseCase: GetTrendingGifsUseCase(repository),
      getTrendingStickersUseCase: GetTrendingStickersUseCase(repository),
      searchStickersUseCase: SearchStickersUseCase(repository),
      type: type,
      rating: rating,
      pageSize: pageSize,
    );
  }

  /// Creates a controller from individually supplied use cases.
  ///
  /// Useful for tests and for callers that want to substitute a single
  /// operation. All four are required — making them optional would turn a
  /// wiring mistake into a runtime failure instead of a compile error.
  GiphyPaginationController.fromUseCases({
    required this.searchGifsUseCase,
    required this.getTrendingGifsUseCase,
    required this.getTrendingStickersUseCase,
    required this.searchStickersUseCase,
    GiphyType type = GiphyType.gif,
    this.rating,
    int pageSize = 25,
  })  : _type = type,
        pageSize = pageSize < 1
            ? 1
            : (pageSize > maxPageSize ? maxPageSize : pageSize);

  /// Largest page size GIPHY accepts. [pageSize] is clamped to this.
  static const int maxPageSize = 50;

  /// The content type currently being browsed.
  GiphyType get type => _type;

  /// The loaded results, in arrival order.
  ///
  /// Unmodifiable: mutating controller state from outside would desynchronise
  /// paging. The view is rebuilt only when results actually change, so its
  /// identity is stable between notifications and safe to use in equality-based
  /// rebuild checks.
  List<GiphyGif> get gifs => _gifsView;

  /// Whether a request is currently in flight.
  bool get isLoading => _isLoading;

  /// Whether another page is believed to be available.
  bool get hasMore => _hasMore;

  /// The most recent error, or `null` when the last load succeeded.
  ///
  /// Cancellations are never reported here.
  GiphyException? get error => _error;

  /// The active search term, or `null` when showing trending content.
  String? get query => _query;

  /// Whether the controller has nothing to show and is not busy.
  bool get isEmpty => _gifs.isEmpty && !_isLoading && _error == null;

  /// Switches between GIFs and stickers, re-running the current query.
  ///
  /// Takes effect immediately even mid-request.
  void setType(GiphyType type) {
    if (_type == type) return;
    _type = type;
    unawaited(_restart());
  }

  /// Runs a new search for [query], replacing any existing results.
  ///
  /// An empty or whitespace-only [query] falls back to [loadTrending].
  Future<void> search(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return loadTrending();
    _query = trimmed;
    return _restart();
  }

  /// Loads trending content, replacing any existing results.
  Future<void> loadTrending() {
    _query = null;
    return _restart();
  }

  /// Retries after a failure.
  ///
  /// Starts over when nothing has loaded yet, otherwise re-requests the page
  /// that failed so already-loaded results are preserved.
  Future<void> retry() {
    if (_gifs.isEmpty) return _restart();
    _error = null;
    _hasMore = true;
    _safeNotifyListeners();
    return loadMore();
  }

  /// Discards all results and cancels any in-flight request, without loading
  /// anything new.
  void reset() {
    _resetState();
    _safeNotifyListeners();
  }

  /// Clears every piece of paging state and abandons the pending request.
  ///
  /// Deliberately silent: [_restart] clears and immediately reloads, and
  /// listeners should see one notification for that, not two.
  void _resetState() {
    _cancelInFlight();
    _setGifs(const []);
    _offset = 0;
    _hasMore = true;
    _error = null;
    _isLoading = false;
  }

  /// Replaces the result list and its public unmodifiable view together.
  void _setGifs(List<GiphyGif> gifs) {
    _gifs = gifs;
    _gifsView = UnmodifiableListView(gifs);
  }

  /// Clears state and immediately loads the first page.
  Future<void> _restart() {
    _resetState();
    return loadMore();
  }

  /// Cancels the pending request and invalidates its results.
  void _cancelInFlight() {
    _generation++;
    _cancelToken?.cancel('superseded by a newer request');
    _cancelToken = null;
  }

  /// Appends the next page of results.
  ///
  /// Does nothing when a request is already in flight, when the end of the
  /// catalogue has been reached, or after [dispose].
  Future<void> loadMore() async {
    if (_isLoading || !_hasMore || _isDisposed) return;

    final generation = _generation;
    final cancelToken = CancelToken();
    _cancelToken = cancelToken;
    _isLoading = true;
    _error = null;
    _safeNotifyListeners();

    try {
      final response = await _fetchPage(cancelToken);
      if (_isStale(generation)) return;

      _setGifs([..._gifs, ...response.data]);
      _offset += response.data.length;
      _hasMore = (response.pagination?.hasMore ?? false) &&
          response.data.isNotEmpty &&
          _offset <= GiphyPagination.maxOffset;
    } on GiphyCancelledException {
      // Expected whenever a newer request supersedes this one — not an error.
      return;
    } on GiphyException catch (e) {
      if (_isStale(generation)) return;
      _error = e;
    } catch (e) {
      if (_isStale(generation)) return;
      _error = GiphyUnknownException(e.toString());
    } finally {
      // A superseded request must not clear the loading flag: the request that
      // replaced it owns that state now.
      if (!_isStale(generation)) {
        _isLoading = false;
        _safeNotifyListeners();
      }
    }
  }

  /// Whether the request that started at [generation] has been superseded.
  bool _isStale(int generation) => generation != _generation || _isDisposed;

  /// Dispatches to the use case matching the current [type] and query mode.
  Future<GiphyResponseContainer<List<GiphyGif>>> _fetchPage(
    CancelToken cancelToken,
  ) {
    final query = _query;
    final isSearching = query != null && query.isNotEmpty;

    return switch ((_type, isSearching)) {
      (GiphyType.gif, true) => searchGifsUseCase(
          SearchGifsParams(
            query: query!,
            limit: pageSize,
            offset: _offset,
            rating: rating,
            cancelToken: cancelToken,
          ),
        ),
      (GiphyType.sticker, true) => searchStickersUseCase(
          SearchStickersParams(
            query: query!,
            limit: pageSize,
            offset: _offset,
            rating: rating,
            cancelToken: cancelToken,
          ),
        ),
      (GiphyType.gif, false) => getTrendingGifsUseCase(
          GetTrendingGifsParams(
            limit: pageSize,
            offset: _offset,
            rating: rating,
            cancelToken: cancelToken,
          ),
        ),
      (GiphyType.sticker, false) => getTrendingStickersUseCase(
          GetTrendingGifsParams(
            limit: pageSize,
            offset: _offset,
            rating: rating,
            cancelToken: cancelToken,
          ),
        ),
    };
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cancelInFlight();
    super.dispose();
  }
}
