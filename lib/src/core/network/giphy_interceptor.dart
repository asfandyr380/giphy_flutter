import 'package:dio/dio.dart';

/// Attaches the GIPHY API key to every outgoing request.
///
/// The key is injected as the `api_key` query parameter, which is the only
/// authentication scheme the GIPHY REST API supports.
class GiphyInterceptor extends Interceptor {
  /// The GIPHY API key to attach.
  final String apiKey;

  /// Creates an interceptor that signs requests with [apiKey].
  GiphyInterceptor({required this.apiKey});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Only set the key when absent so an explicit per-request override wins.
    options.queryParameters.putIfAbsent('api_key', () => apiKey);
    handler.next(options);
  }
}
