import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/core/error/giphy_exceptions.dart';
import 'package:giphy_flutter/src/core/network/giphy_interceptor.dart';
import 'package:giphy_flutter/src/data/models/giphy_models.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';

/// Low-level access to the GIPHY REST API.
///
/// Every method translates transport and decoding failures into a
/// [GiphyException] subtype, so callers never see a raw [DioException] or a
/// `TypeError` from JSON decoding.
abstract class GiphyRemoteDataSource {
  /// Searches GIFs matching [query].
  Future<GiphyResponse<List<GiphyGifModel>>> searchGifs({
    required String query,
    int limit,
    int offset,
    String? rating,
    CancelToken? cancelToken,
  });

  /// Fetches currently trending GIFs.
  Future<GiphyResponse<List<GiphyGifModel>>> trendingGifs({
    int limit,
    int offset,
    String? rating,
    CancelToken? cancelToken,
  });

  /// Fetches a single random GIF, optionally constrained to [tag].
  Future<GiphyResponse<GiphyGifModel>> randomGif({
    String? tag,
    String? rating,
    CancelToken? cancelToken,
  });

  /// Searches stickers matching [query].
  Future<GiphyResponse<List<GiphyGifModel>>> searchStickers({
    required String query,
    int limit,
    int offset,
    String? rating,
    CancelToken? cancelToken,
  });

  /// Fetches currently trending stickers.
  Future<GiphyResponse<List<GiphyGifModel>>> trendingStickers({
    int limit,
    int offset,
    String? rating,
    CancelToken? cancelToken,
  });

  /// Releases the underlying HTTP client.
  ///
  /// After this call the data source must not be used again.
  void close();
}

/// Default [GiphyRemoteDataSource] backed by Dio.
class GiphyRemoteDataSourceImpl implements GiphyRemoteDataSource {
  /// Base URL of the GIPHY v1 REST API.
  static const String baseUrl = 'https://api.giphy.com/v1';

  /// Largest page size GIPHY accepts; larger values are silently clamped.
  static const int maxLimit = 50;

  final Dio _dio;

  /// Creates a data source that signs requests with [apiKey].
  ///
  /// Pass [dio] to supply a pre-configured client — useful in tests, where a
  /// mock [HttpClientAdapter] can be installed on it. The base URL, timeouts
  /// and the API-key interceptor are applied to whichever client is used.
  ///
  /// [connectTimeout] and [receiveTimeout] guard against requests that would
  /// otherwise hang indefinitely.
  GiphyRemoteDataSourceImpl({
    required String apiKey,
    Dio? dio,
    Duration connectTimeout = const Duration(seconds: 10),
    Duration receiveTimeout = const Duration(seconds: 20),
  }) : _dio = dio ?? Dio() {
    _dio.options = _dio.options.copyWith(
      baseUrl: baseUrl,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      // GIPHY signals errors with status codes; let Dio raise for them so the
      // mapping below is the single place that classifies failures.
      responseType: ResponseType.json,
    );
    _dio.interceptors.add(GiphyInterceptor(apiKey: apiKey));
  }

  /// Issues a GET request and decodes the response envelope.
  ///
  /// Decoding happens inside the same `try` as the request so that a malformed
  /// payload surfaces as [GiphyParseException] rather than escaping the
  /// package's exception hierarchy.
  Future<GiphyResponse<T>> _get<T>({
    required String path,
    required Map<String, dynamic> queryParameters,
    required T Function(Object? json) decodeData,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );

      final body = response.data;
      if (body is! Map<dynamic, dynamic>) {
        throw GiphyParseException(
          'Expected a JSON object from $path but received '
          '${body.runtimeType}.',
        );
      }

      final json = Map<String, dynamic>.from(body);
      _throwIfMetaSignalsError(json, path);
      return GiphyResponse<T>.fromJson(json, decodeData);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } on GiphyException {
      // Already classified (parse failure, or a meta-level error) — preserve it.
      rethrow;
    } catch (e) {
      throw GiphyParseException('Could not decode the response from $path: $e');
    }
  }

  /// Translates a [DioException] into the matching [GiphyException].
  GiphyException _mapDioException(DioException e) {
    if (e.type == DioExceptionType.cancel) {
      return const GiphyCancelledException();
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const GiphyNetworkException(
        'The request to GIPHY timed out. Check your connection and try again.',
      );
    }

    if (e.type == DioExceptionType.connectionError) {
      return const GiphyNetworkException(
        'Could not reach GIPHY. Check your internet connection.',
      );
    }

    // Dio parses the body before handing it back, so a response that is not
    // valid JSON fails inside Dio rather than in our own decoding. Classify it
    // as a parse failure so callers see it for what it is.
    final cause = e.error;
    if (cause is FormatException) {
      return GiphyParseException(
        'GIPHY returned a body that is not valid JSON: ${cause.message}',
      );
    }

    final statusCode = e.response?.statusCode;
    return switch (statusCode) {
      401 || 403 => const GiphyAuthException(),
      429 => const GiphyRateLimitException(),
      final int code when code >= 500 => const GiphyServerException(),
      _ => GiphyNetworkException(
          e.message ?? 'Network error while calling GIPHY.',
          statusCode: statusCode,
        ),
    };
  }

  /// GIPHY sometimes reports failures in the `meta` block while still returning
  /// HTTP 200. Surface those as first-class errors.
  void _throwIfMetaSignalsError(Map<String, dynamic> json, String path) {
    final meta = json['meta'];
    if (meta is! Map<dynamic, dynamic>) return;

    final status = meta['status'];
    if (status is! num || status < 400) return;

    final code = status.toInt();
    final message = meta['msg'] is String
        ? meta['msg'] as String
        : 'GIPHY reported status $code for $path.';

    throw switch (code) {
      401 || 403 => const GiphyAuthException(),
      429 => const GiphyRateLimitException(),
      final int c when c >= 500 => const GiphyServerException(),
      _ => GiphyNetworkException(message, statusCode: code),
    };
  }

  /// Builds the query map shared by every paginated endpoint, clamping [limit]
  /// and [offset] to the bounds GIPHY enforces.
  Map<String, dynamic> _pagedQuery({
    String? query,
    required int limit,
    required int offset,
    String? rating,
  }) =>
      <String, dynamic>{
        if (query != null) 'q': query,
        'limit': limit.clamp(1, maxLimit),
        'offset': offset.clamp(0, GiphyPagination.maxOffset),
        if (rating != null) 'rating': rating,
      };

  @override
  Future<GiphyResponse<List<GiphyGifModel>>> searchGifs({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  }) =>
      _get(
        path: '/gifs/search',
        queryParameters: _pagedQuery(
          query: query,
          limit: limit,
          offset: offset,
          rating: rating,
        ),
        decodeData: GiphyResponse.gifListFromJson,
        cancelToken: cancelToken,
      );

  @override
  Future<GiphyResponse<List<GiphyGifModel>>> trendingGifs({
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  }) =>
      _get(
        path: '/gifs/trending',
        queryParameters: _pagedQuery(
          limit: limit,
          offset: offset,
          rating: rating,
        ),
        decodeData: GiphyResponse.gifListFromJson,
        cancelToken: cancelToken,
      );

  @override
  Future<GiphyResponse<GiphyGifModel>> randomGif({
    String? tag,
    String? rating,
    CancelToken? cancelToken,
  }) =>
      _get(
        path: '/gifs/random',
        queryParameters: <String, dynamic>{
          if (tag != null) 'tag': tag,
          if (rating != null) 'rating': rating,
        },
        decodeData: GiphyResponse.gifFromJson,
        cancelToken: cancelToken,
      );

  @override
  Future<GiphyResponse<List<GiphyGifModel>>> searchStickers({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  }) =>
      _get(
        path: '/stickers/search',
        queryParameters: _pagedQuery(
          query: query,
          limit: limit,
          offset: offset,
          rating: rating,
        ),
        decodeData: GiphyResponse.gifListFromJson,
        cancelToken: cancelToken,
      );

  @override
  Future<GiphyResponse<List<GiphyGifModel>>> trendingStickers({
    int limit = 25,
    int offset = 0,
    String? rating,
    CancelToken? cancelToken,
  }) =>
      _get(
        path: '/stickers/trending',
        queryParameters: _pagedQuery(
          limit: limit,
          offset: offset,
          rating: rating,
        ),
        decodeData: GiphyResponse.gifListFromJson,
        cancelToken: cancelToken,
      );

  @override
  void close() => _dio.close(force: true);
}
