import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';

/// A single, invokable unit of application logic.
///
/// [Type] is what the use case produces; [Params] is the value object carrying
/// its inputs. Instances are callable:
///
/// ```dart
/// final result = await searchGifsUseCase(SearchGifsParams(query: 'cats'));
/// ```
abstract class UseCase<Type, Params> {
  /// Executes the use case with [params].
  Future<Type> call(Params params);
}

/// Inputs for [SearchGifsUseCase].
class SearchGifsParams {
  /// Search term to send to GIPHY.
  final String query;

  /// Page size, clamped to GIPHY's maximum of 50.
  final int limit;

  /// Index of the first result, clamped to [GiphyPagination.maxOffset].
  final int offset;

  /// Optional content-rating filter.
  final GiphyRating? rating;

  /// Token used to abandon the request.
  final CancelToken? cancelToken;

  /// Creates search parameters.
  const SearchGifsParams({
    required this.query,
    this.limit = 25,
    this.offset = 0,
    this.rating,
    this.cancelToken,
  });
}

/// Searches GIPHY's GIF catalogue.
class SearchGifsUseCase
    implements UseCase<GiphyResponseContainer<List<GiphyGif>>, SearchGifsParams> {
  /// Repository this use case reads from.
  final GiphyRepository repository;

  /// Creates the use case over [repository].
  const SearchGifsUseCase(this.repository);

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> call(SearchGifsParams params) {
    return repository.searchGifs(
      query: params.query,
      limit: params.limit,
      offset: params.offset,
      rating: params.rating,
      cancelToken: params.cancelToken,
    );
  }
}

/// Inputs for the trending use cases, which take no search term.
class GetTrendingGifsParams {
  /// Page size, clamped to GIPHY's maximum of 50.
  final int limit;

  /// Index of the first result, clamped to [GiphyPagination.maxOffset].
  final int offset;

  /// Optional content-rating filter.
  final GiphyRating? rating;

  /// Token used to abandon the request.
  final CancelToken? cancelToken;

  /// Creates trending parameters.
  const GetTrendingGifsParams({
    this.limit = 25,
    this.offset = 0,
    this.rating,
    this.cancelToken,
  });
}

/// Fetches GIPHY's trending GIFs.
class GetTrendingGifsUseCase
    implements
        UseCase<GiphyResponseContainer<List<GiphyGif>>, GetTrendingGifsParams> {
  /// Repository this use case reads from.
  final GiphyRepository repository;

  /// Creates the use case over [repository].
  const GetTrendingGifsUseCase(this.repository);

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> call(
    GetTrendingGifsParams params,
  ) {
    return repository.trendingGifs(
      limit: params.limit,
      offset: params.offset,
      rating: params.rating,
      cancelToken: params.cancelToken,
    );
  }
}

/// Fetches GIPHY's trending stickers.
///
/// Shares [GetTrendingGifsParams] with [GetTrendingGifsUseCase] because the two
/// endpoints accept identical inputs.
class GetTrendingStickersUseCase
    implements
        UseCase<GiphyResponseContainer<List<GiphyGif>>, GetTrendingGifsParams> {
  /// Repository this use case reads from.
  final GiphyRepository repository;

  /// Creates the use case over [repository].
  const GetTrendingStickersUseCase(this.repository);

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> call(
    GetTrendingGifsParams params,
  ) {
    return repository.trendingStickers(
      limit: params.limit,
      offset: params.offset,
      rating: params.rating,
      cancelToken: params.cancelToken,
    );
  }
}

/// Inputs for [SearchStickersUseCase].
class SearchStickersParams {
  /// Search term to send to GIPHY.
  final String query;

  /// Page size, clamped to GIPHY's maximum of 50.
  final int limit;

  /// Index of the first result, clamped to [GiphyPagination.maxOffset].
  final int offset;

  /// Optional content-rating filter.
  final GiphyRating? rating;

  /// Token used to abandon the request.
  final CancelToken? cancelToken;

  /// Creates sticker-search parameters.
  const SearchStickersParams({
    required this.query,
    this.limit = 25,
    this.offset = 0,
    this.rating,
    this.cancelToken,
  });
}

/// Searches GIPHY's sticker catalogue.
class SearchStickersUseCase
    implements
        UseCase<GiphyResponseContainer<List<GiphyGif>>, SearchStickersParams> {
  /// Repository this use case reads from.
  final GiphyRepository repository;

  /// Creates the use case over [repository].
  const SearchStickersUseCase(this.repository);

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> call(
    SearchStickersParams params,
  ) {
    return repository.searchStickers(
      query: params.query,
      limit: params.limit,
      offset: params.offset,
      rating: params.rating,
      cancelToken: params.cancelToken,
    );
  }
}
