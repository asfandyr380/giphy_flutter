/// Base class for every error surfaced by the `giphy_flutter` package.
///
/// The hierarchy is `sealed`, so an exhaustive `switch` over a caught
/// [GiphyException] is checked by the compiler:
///
/// ```dart
/// try {
///   await repository.trendingGifs();
/// } on GiphyException catch (e) {
///   final message = switch (e) {
///     GiphyAuthException() => 'Check your API key.',
///     GiphyRateLimitException() => 'Slow down a moment.',
///     GiphyCancelledException() => '',
///     _ => e.message,
///   };
/// }
/// ```
sealed class GiphyException implements Exception {
  /// Human-readable description of what went wrong.
  ///
  /// Safe to show to end users; it never contains the API key.
  final String message;

  /// Creates an exception carrying [message].
  const GiphyException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// A transport-level failure: no connectivity, DNS failure, timeout, or an
/// HTTP status that has no more specific mapping.
class GiphyNetworkException extends GiphyException {
  /// HTTP status code, when the failure happened after a response was received.
  final int? statusCode;

  /// Creates a network exception, optionally tagged with a [statusCode].
  const GiphyNetworkException(super.message, {this.statusCode});
}

/// GIPHY rejected the request because the rate limit was exceeded (HTTP 429).
class GiphyRateLimitException extends GiphyException {
  /// Creates a rate-limit exception.
  const GiphyRateLimitException()
    : super('Rate limit exceeded. Please try again later.');
}

/// The API key is missing, malformed, or not authorised (HTTP 401/403).
class GiphyAuthException extends GiphyException {
  /// Creates an authentication exception.
  const GiphyAuthException() : super('Invalid API Key.');
}

/// GIPHY returned a 5xx response.
class GiphyServerException extends GiphyException {
  /// Creates a server-side exception.
  const GiphyServerException()
    : super('GIPHY server is currently unavailable.');
}

/// The request was cancelled before it completed — usually because a newer
/// search superseded it, or the widget was disposed.
///
/// This is a normal part of the request lifecycle rather than a failure, so
/// UI code should generally swallow it instead of showing an error state.
class GiphyCancelledException extends GiphyException {
  /// Creates a cancellation exception, optionally explaining the trigger.
  const GiphyCancelledException([String message = 'Request was cancelled.'])
    : super(message);
}

/// GIPHY responded successfully but the payload could not be understood.
///
/// Thrown when a required field is absent or has an unexpected type, which in
/// practice means the API changed shape or returned a partial record.
class GiphyParseException extends GiphyException {
  /// Creates a parse exception describing the field or shape that failed.
  const GiphyParseException(super.message);
}

/// An error that does not fit any other category.
class GiphyUnknownException extends GiphyException {
  /// Creates an unknown-error exception.
  const GiphyUnknownException(super.message);
}
