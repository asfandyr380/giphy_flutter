import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/core/error/giphy_exceptions.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';

/// Domain-facing contract for reading GIFs and stickers from GIPHY.
///
/// Implementations translate every failure into a [GiphyException] subtype.
/// Pass a [CancelToken] to abandon an in-flight request; the resulting future
/// completes with a [GiphyCancelledException].
abstract class GiphyRepository {
  /// Searches GIFs matching [query].
  ///
  /// [limit] is clamped to GIPHY's maximum page size of 50, and [offset] to its
  /// ceiling of [GiphyPagination.maxOffset].
  Future<GiphyResponseContainer<List<GiphyGif>>> searchGifs({
    required String query,
    int limit,
    int offset,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  /// Fetches currently trending GIFs.
  Future<GiphyResponseContainer<List<GiphyGif>>> trendingGifs({
    int limit,
    int offset,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  /// Fetches a single random GIF, optionally constrained to [tag].
  ///
  /// The returned container has a `null` [GiphyResponseContainer.pagination],
  /// since GIPHY sends no paging metadata for this endpoint.
  Future<GiphyResponseContainer<GiphyGif>> randomGif({
    String? tag,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  /// Searches stickers matching [query].
  Future<GiphyResponseContainer<List<GiphyGif>>> searchStickers({
    required String query,
    int limit,
    int offset,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  /// Fetches currently trending stickers.
  Future<GiphyResponseContainer<List<GiphyGif>>> trendingStickers({
    int limit,
    int offset,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  /// Releases the underlying HTTP client.
  ///
  /// After this call the repository must not be used again.
  void close();
}

/// A successful repository result: the [data] payload plus optional paging
/// metadata.
///
/// This exists so the domain layer can expose paging information without
/// leaking the data layer's JSON envelope.
class GiphyResponseContainer<T> {
  /// The requested payload.
  final T data;

  /// Paging metadata, or `null` for endpoints that do not paginate.
  final GiphyPagination? pagination;

  /// Creates a result container.
  const GiphyResponseContainer({
    required this.data,
    this.pagination,
  });
}
