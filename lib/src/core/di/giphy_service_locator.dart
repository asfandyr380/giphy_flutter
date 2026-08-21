import 'package:giphy_flutter/src/data/repositories/giphy_repository_impl.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';
import 'package:giphy_flutter/src/domain/usecases/giphy_usecases.dart';

/// Caches one wired-up dependency graph per GIPHY API key.
///
/// Sharing a graph means widgets opened repeatedly reuse a single HTTP client
/// and its connection pool instead of building a new one each time.
///
/// Access is reference-counted. Every [acquire] must be balanced by a
/// [release]; when the last holder releases a key, its HTTP client is closed
/// and the entry evicted, so neither the client nor the API key is retained for
/// the lifetime of the process.
///
/// ```dart
/// final deps = GiphyServiceLocator.instance.acquire(apiKey);
/// try {
///   await deps.repository.trendingGifs();
/// } finally {
///   GiphyServiceLocator.instance.release(apiKey);
/// }
/// ```
class GiphyServiceLocator {
  GiphyServiceLocator._internal();

  static final GiphyServiceLocator _instance = GiphyServiceLocator._internal();

  /// The shared locator.
  static GiphyServiceLocator get instance => _instance;

  /// Returns the shared locator.
  ///
  /// Equivalent to [instance]; retained so existing call sites keep working.
  factory GiphyServiceLocator() => _instance;

  final Map<String, _CacheEntry> _cache = {};

  /// Number of API keys currently held. Exposed for tests and diagnostics.
  int get cachedKeyCount => _cache.length;

  /// Number of outstanding [acquire] calls for [apiKey].
  ///
  /// Zero for a key that is not cached. Exposed for tests and diagnostics.
  int holderCount(String apiKey) => _cache[apiKey]?.holders ?? 0;

  /// Returns the dependency graph for [apiKey], creating it on first use, and
  /// records one additional holder.
  ///
  /// Balance every call with [release].
  GiphyDependencies acquire(String apiKey) {
    final entry = _cache.putIfAbsent(
      apiKey,
      () => _CacheEntry(GiphyDependencies.forApiKey(apiKey)),
    );
    entry.holders++;
    return entry.dependencies;
  }

  /// Records that one holder is finished with [apiKey].
  ///
  /// When the count reaches zero the HTTP client is closed and the entry is
  /// evicted. Releasing an unknown key is a no-op.
  void release(String apiKey) {
    final entry = _cache[apiKey];
    if (entry == null) return;

    entry.holders--;
    if (entry.holders > 0) return;

    _cache.remove(apiKey);
    entry.dependencies.repository.close();
  }

  /// Installs a pre-built graph for [apiKey] instead of letting the locator
  /// build one on demand.
  ///
  /// Use this to supply a repository backed by a custom HTTP client — a proxy, a
  /// logging interceptor, or a fake in tests — and everything that resolves
  /// dependencies through the locator, `GiphyBottomSheet` included, will use it.
  ///
  /// The registered graph starts with no holders and is closed and evicted once
  /// the last [acquire] is released, exactly like one built on demand.
  ///
  /// Throws a [StateError] if [apiKey] is already in use, since closing a graph
  /// out from under a live holder would break it. Call [clear] first if you mean
  /// to replace it regardless.
  void register(String apiKey, GiphyDependencies dependencies) {
    final existing = _cache[apiKey];
    if (existing != null && existing.holders > 0) {
      throw StateError(
        'Cannot register dependencies for an API key with '
        '${existing.holders} active holder(s). Release them first, or call '
        'clear().',
      );
    }

    existing?.dependencies.repository.close();
    _cache[apiKey] = _CacheEntry(dependencies);
  }

  /// Closes and evicts every cached graph, regardless of holder counts.
  ///
  /// Intended for application teardown and for isolating tests from one
  /// another.
  void clear() {
    for (final entry in _cache.values) {
      entry.dependencies.repository.close();
    }
    _cache.clear();
  }
}

/// One cache slot: a dependency graph plus the number of holders using it.
class _CacheEntry {
  _CacheEntry(this.dependencies);

  final GiphyDependencies dependencies;
  int holders = 0;
}

/// A fully wired GIPHY dependency graph: a repository plus the use cases built
/// over it.
class GiphyDependencies {
  /// Repository every use case here reads from.
  ///
  /// Owned by this graph — calling `close()` on it directly will break the use
  /// cases. Let [GiphyServiceLocator.release] handle it.
  final GiphyRepository repository;

  /// Use case for searching GIFs.
  final SearchGifsUseCase searchGifsUseCase;

  /// Use case for trending GIFs.
  final GetTrendingGifsUseCase getTrendingGifsUseCase;

  /// Use case for trending stickers.
  final GetTrendingStickersUseCase getTrendingStickersUseCase;

  /// Use case for searching stickers.
  final SearchStickersUseCase searchStickersUseCase;

  /// Builds a graph over [repository], which the graph then owns.
  ///
  /// Pair with [GiphyServiceLocator.register] to route the package's widgets
  /// through a repository you configured yourself.
  factory GiphyDependencies.fromRepository(GiphyRepository repository) {
    return GiphyDependencies._internal(
      repository: repository,
      searchGifsUseCase: SearchGifsUseCase(repository),
      getTrendingGifsUseCase: GetTrendingGifsUseCase(repository),
      getTrendingStickersUseCase: GetTrendingStickersUseCase(repository),
      searchStickersUseCase: SearchStickersUseCase(repository),
    );
  }

  /// Builds a graph talking to GIPHY's live API with [apiKey].
  factory GiphyDependencies.forApiKey(String apiKey) =>
      GiphyDependencies.fromRepository(
        GiphyRepositoryImpl.withApiKey(apiKey),
      );

  GiphyDependencies._internal({
    required this.repository,
    required this.searchGifsUseCase,
    required this.getTrendingGifsUseCase,
    required this.getTrendingStickersUseCase,
    required this.searchStickersUseCase,
  });
}
