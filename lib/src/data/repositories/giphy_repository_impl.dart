import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/data/datasources/giphy_remote_data_source.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';

/// Default [GiphyRepository], delegating to a [GiphyRemoteDataSource] and
/// mapping data-layer models onto domain entities.
///
/// Construct it with [GiphyRepositoryImpl.withApiKey] for the common case:
///
/// ```dart
/// final repository = GiphyRepositoryImpl.withApiKey('YOUR_GIPHY_API_KEY');
/// final trending = await repository.trendingGifs(limit: 30);
/// // ...
/// repository.close();
/// ```
class GiphyRepositoryImpl implements GiphyRepository {
  /// The data source this repository reads from.
  final GiphyRemoteDataSource remoteDataSource;

  /// Creates a repository over an existing [remoteDataSource].
  ///
  /// Prefer [GiphyRepositoryImpl.withApiKey] unless you need to supply a custom
  /// or mocked data source.
  GiphyRepositoryImpl({required this.remoteDataSource});

  /// Creates a repository wired to GIPHY's live API using [apiKey].
  ///
  /// Pass [dio] to supply a pre-configured HTTP client, and [connectTimeout] /
  /// [receiveTimeout] to override the defaults of 10s and 20s.
  factory GiphyRepositoryImpl.withApiKey(
    String apiKey, {
    Dio? dio,
    Duration connectTimeout = const Duration(seconds: 10),
    Duration receiveTimeout = const Duration(seconds: 20),
  }) {
    return GiphyRepositoryImpl(
      remoteDataSource: GiphyRemoteDataSourceImpl(
        apiKey: apiKey,
        dio: dio,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
      ),
    );
  }

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> searchGifs({
    required String query,
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) async {
    final response = await remoteDataSource.searchGifs(
      query: query,
      limit: limit,
      offset: offset,
      rating: rating?.value,
      cancelToken: cancelToken,
    );

    return GiphyResponseContainer(
      data: response.data,
      pagination: response.pagination,
    );
  }

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> trendingGifs({
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) async {
    final response = await remoteDataSource.trendingGifs(
      limit: limit,
      offset: offset,
      rating: rating?.value,
      cancelToken: cancelToken,
    );

    return GiphyResponseContainer(
      data: response.data,
      pagination: response.pagination,
    );
  }

  @override
  Future<GiphyResponseContainer<GiphyGif>> randomGif({
    String? tag,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) async {
    final response = await remoteDataSource.randomGif(
      tag: tag,
      rating: rating?.value,
      cancelToken: cancelToken,
    );

    return GiphyResponseContainer(
      data: response.data,
      pagination: response.pagination,
    );
  }

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> searchStickers({
    required String query,
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) async {
    final response = await remoteDataSource.searchStickers(
      query: query,
      limit: limit,
      offset: offset,
      rating: rating?.value,
      cancelToken: cancelToken,
    );

    return GiphyResponseContainer(
      data: response.data,
      pagination: response.pagination,
    );
  }

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> trendingStickers({
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) async {
    final response = await remoteDataSource.trendingStickers(
      limit: limit,
      offset: offset,
      rating: rating?.value,
      cancelToken: cancelToken,
    );

    return GiphyResponseContainer(
      data: response.data,
      pagination: response.pagination,
    );
  }

  @override
  void close() => remoteDataSource.close();
}
