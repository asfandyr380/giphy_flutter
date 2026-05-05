import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/core/error/giphy_exceptions.dart';
import 'package:giphy_flutter/src/core/network/giphy_interceptor.dart';
import 'package:giphy_flutter/src/data/models/giphy_models.dart';

abstract class GiphyRemoteDataSource {
  Future<GiphyResponse<List<GiphyGifModel>>> searchGifs({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  });

  Future<GiphyResponse<List<GiphyGifModel>>> trendingGifs({
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  });

  Future<GiphyResponse<GiphyGifModel>> randomGif({
    String? tag,
    String? rating,
    CancelToken? cancelToken,
  });

  Future<GiphyResponse<List<GiphyGifModel>>> searchStickers({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  });

  Future<GiphyResponse<List<GiphyGifModel>>> trendingStickers({
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  });
}

class GiphyRemoteDataSourceImpl implements GiphyRemoteDataSource {
  final Dio _dio;

  GiphyRemoteDataSourceImpl({required String apiKey})
      : _dio = Dio(BaseOptions(baseUrl: 'https://api.giphy.com/v1')) {
    _dio.interceptors.add(GiphyInterceptor(apiKey: apiKey));
  }

  Future<T> _performRequest<T>(Future<Response> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw GiphyUnknownException('Request cancelled');
      }
      
      final statusCode = e.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        throw GiphyAuthException();
      } else if (statusCode == 429) {
        throw GiphyRateLimitException();
      } else if (statusCode != null && statusCode >= 500) {
        throw GiphyServerException();
      }
      throw GiphyNetworkException(e.message ?? 'Network error', statusCode: statusCode);
    } catch (e) {
      throw GiphyUnknownException(e.toString());
    }
  }

  @override
  Future<GiphyResponse<List<GiphyGifModel>>> searchGifs({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  }) async {
    final data = await _performRequest(() => _dio.get(
          '/gifs/search',
          queryParameters: {
            'q': query,
            'limit': limit,
            'offset': offset,
            if (rating != null) 'rating': rating,
          },
          cancelToken: cancelToken,
        ));

    return GiphyResponse<List<GiphyGifModel>>.fromJson(
      data,
      (json) => (json as List)
          .map((e) => GiphyGifModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  Future<GiphyResponse<List<GiphyGifModel>>> trendingGifs({
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  }) async {
    final data = await _performRequest(() => _dio.get(
          '/gifs/trending',
          queryParameters: {
            'limit': limit,
            'offset': offset,
            if (rating != null) 'rating': rating,
          },
          cancelToken: cancelToken,
        ));

    return GiphyResponse<List<GiphyGifModel>>.fromJson(
      data,
      (json) => (json as List)
          .map((e) => GiphyGifModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  Future<GiphyResponse<GiphyGifModel>> randomGif({
    String? tag,
    String? rating,
    CancelToken? cancelToken,
  }) async {
    final data = await _performRequest(() => _dio.get(
          '/gifs/random',
          queryParameters: {
            if (tag != null) 'tag': tag,
            if (rating != null) 'rating': rating,
          },
          cancelToken: cancelToken,
        ));

    return GiphyResponse<GiphyGifModel>.fromJson(
      data,
      (json) => GiphyGifModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<GiphyResponse<List<GiphyGifModel>>> searchStickers({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  }) async {
    final data = await _performRequest(() => _dio.get(
          '/stickers/search',
          queryParameters: {
            'q': query,
            'limit': limit,
            'offset': offset,
            if (rating != null) 'rating': rating,
          },
          cancelToken: cancelToken,
        ));

    return GiphyResponse<List<GiphyGifModel>>.fromJson(
      data,
      (json) => (json as List)
          .map((e) => GiphyGifModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  Future<GiphyResponse<List<GiphyGifModel>>> trendingStickers({
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  }) async {
    final data = await _performRequest(() => _dio.get(
          '/stickers/trending',
          queryParameters: {
            'limit': limit,
            'offset': offset,
            if (rating != null) 'rating': rating,
          },
          cancelToken: cancelToken,
        ));

    return GiphyResponse<List<GiphyGifModel>>.fromJson(
      data,
      (json) => (json as List)
          .map((e) => GiphyGifModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
