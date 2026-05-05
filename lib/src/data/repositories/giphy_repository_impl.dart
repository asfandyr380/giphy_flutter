import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/core/network/giphy_interceptor.dart';
import 'package:giphy_flutter/src/data/models/giphy_models.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';

class GiphyRepositoryImpl implements GiphyRepository {
  final Dio _dio;

  GiphyRepositoryImpl({required String apiKey, bool debug = false})
    : _dio = Dio(BaseOptions(baseUrl: 'https://api.giphy.com/v1')) {
    _dio.interceptors.add(GiphyInterceptor(apiKey: apiKey));
  }

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> searchGifs({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
  }) async {
    final response = await _dio.get(
      '/gifs/search',
      queryParameters: {
        'q': query,
        'limit': limit,
        'offset': offset,
        if (rating != null) 'rating': rating,
      },
    );

    final giphyResponse = GiphyResponse<List<GiphyGifModel>>.fromJson(
      response.data,
      (json) => (json as List)
          .map((e) => GiphyGifModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

    return GiphyResponseContainer(
      data: giphyResponse.data,
      pagination: giphyResponse.pagination,
    );
  }

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> trendingGifs({
    int limit = 25,
    int offset = 0,
    String? rating,
  }) async {
    final response = await _dio.get(
      '/gifs/trending',
      queryParameters: {
        'limit': limit,
        'offset': offset,
        if (rating != null) 'rating': rating,
      },
    );

    final giphyResponse = GiphyResponse<List<GiphyGifModel>>.fromJson(
      response.data,
      (json) => (json as List)
          .map((e) => GiphyGifModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

    return GiphyResponseContainer(
      data: giphyResponse.data,
      pagination: giphyResponse.pagination,
    );
  }

  @override
  Future<GiphyResponseContainer<GiphyGif>> randomGif({
    String? tag,
    String? rating,
  }) async {
    final response = await _dio.get(
      '/gifs/random',
      queryParameters: {
        if (tag != null) 'tag': tag,
        if (rating != null) 'rating': rating,
      },
    );

    final giphyResponse = GiphyResponse<GiphyGifModel>.fromJson(
      response.data,
      (json) => GiphyGifModel.fromJson(json as Map<String, dynamic>),
    );

    return GiphyResponseContainer(
      data: giphyResponse.data,
      pagination: giphyResponse.pagination,
    );
  }

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> searchStickers({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
  }) async {
    final response = await _dio.get(
      '/stickers/search',
      queryParameters: {
        'q': query,
        'limit': limit,
        'offset': offset,
        if (rating != null) 'rating': rating,
      },
    );

    final giphyResponse = GiphyResponse<List<GiphyGifModel>>.fromJson(
      response.data,
      (json) => (json as List)
          .map((e) => GiphyGifModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

    return GiphyResponseContainer(
      data: giphyResponse.data,
      pagination: giphyResponse.pagination,
    );
  }
}
