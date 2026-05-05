import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/data/datasources/giphy_remote_data_source.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';

class GiphyRepositoryImpl implements GiphyRepository {
  final GiphyRemoteDataSource remoteDataSource;

  GiphyRepositoryImpl({required this.remoteDataSource});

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
}
