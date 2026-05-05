import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';

abstract class UseCase<Type, Params> {
  Future<Type> call(Params params);
}

class SearchGifsParams {
  final String query;
  final int limit;
  final int offset;
  final GiphyRating? rating;
  final CancelToken? cancelToken;

  SearchGifsParams({
    required this.query,
    this.limit = 25,
    this.offset = 0,
    this.rating,
    this.cancelToken,
  });
}

class SearchGifsUseCase implements UseCase<GiphyResponseContainer<List<GiphyGif>>, SearchGifsParams> {
  final GiphyRepository repository;

  SearchGifsUseCase(this.repository);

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

class GetTrendingGifsParams {
  final int limit;
  final int offset;
  final GiphyRating? rating;
  final CancelToken? cancelToken;

  GetTrendingGifsParams({
    this.limit = 25,
    this.offset = 0,
    this.rating,
    this.cancelToken,
  });
}

class GetTrendingGifsUseCase implements UseCase<GiphyResponseContainer<List<GiphyGif>>, GetTrendingGifsParams> {
  final GiphyRepository repository;

  GetTrendingGifsUseCase(this.repository);

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> call(GetTrendingGifsParams params) {
    return repository.trendingGifs(
      limit: params.limit,
      offset: params.offset,
      rating: params.rating,
      cancelToken: params.cancelToken,
    );
  }
}

class GetTrendingStickersUseCase implements UseCase<GiphyResponseContainer<List<GiphyGif>>, GetTrendingGifsParams> {
  final GiphyRepository repository;

  GetTrendingStickersUseCase(this.repository);

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> call(GetTrendingGifsParams params) {
    return repository.trendingStickers(
      limit: params.limit,
      offset: params.offset,
      rating: params.rating,
      cancelToken: params.cancelToken,
    );
  }
}

class SearchStickersParams {
  final String query;
  final int limit;
  final int offset;
  final GiphyRating? rating;
  final CancelToken? cancelToken;

  SearchStickersParams({
    required this.query,
    this.limit = 25,
    this.offset = 0,
    this.rating,
    this.cancelToken,
  });
}

class SearchStickersUseCase implements UseCase<GiphyResponseContainer<List<GiphyGif>>, SearchStickersParams> {
  final GiphyRepository repository;

  SearchStickersUseCase(this.repository);

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> call(SearchStickersParams params) {
    return repository.searchStickers(
      query: params.query,
      limit: params.limit,
      offset: params.offset,
      rating: params.rating,
      cancelToken: params.cancelToken,
    );
  }
}
