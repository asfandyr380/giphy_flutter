sealed class GiphyException implements Exception {
  final String message;
  GiphyException(this.message);

  @override
  String toString() => 'GiphyException: $message';
}

class GiphyNetworkException extends GiphyException {
  final int? statusCode;
  GiphyNetworkException(super.message, {this.statusCode});
}

class GiphyRateLimitException extends GiphyException {
  GiphyRateLimitException() : super('Rate limit exceeded. Please try again later.');
}

class GiphyAuthException extends GiphyException {
  GiphyAuthException() : super('Invalid API Key.');
}

class GiphyServerException extends GiphyException {
  GiphyServerException() : super('GIPHY server is currently unavailable.');
}

class GiphyUnknownException extends GiphyException {
  GiphyUnknownException(super.message);
}
