import 'package:dio/dio.dart';

class GiphyInterceptor extends Interceptor {
  final String apiKey;

  GiphyInterceptor({required this.apiKey});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.queryParameters.addAll({'api_key': apiKey});
    return super.onRequest(options, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 429) {
      // Handle rate limit specifically if needed, or just pass through
      // for the repository to handle.
    }
    return super.onError(err, handler);
  }
}
