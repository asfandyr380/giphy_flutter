import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

/// A scripted [HttpClientAdapter] that replays queued replies instead of
/// touching the network.
///
/// Queue one reply per expected request, then assert against [requests] to check
/// what the data source actually sent:
///
/// ```dart
/// final adapter = FakeHttpAdapter()..enqueueJson(searchResponse());
/// final dataSource = GiphyRemoteDataSourceImpl(apiKey: 'k', dio: Dio()..httpClientAdapter = adapter);
/// ```
class FakeHttpAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = <RequestOptions>[];
  final List<_Reply> _replies = <_Reply>[];

  /// Whether [close] has been called.
  bool isClosed = false;

  /// The single request received, for the common one-request case.
  RequestOptions get lastRequest => requests.last;

  /// Queues a JSON body, encoded and served with a JSON content type.
  void enqueueJson(Object? body, {int statusCode = 200}) {
    _replies.add(_Reply.body(jsonEncode(body), statusCode));
  }

  /// Queues a raw body, for exercising responses that are not valid JSON.
  void enqueueRaw(
    String body, {
    int statusCode = 200,
    String contentType = Headers.jsonContentType,
  }) {
    _replies.add(_Reply.body(body, statusCode, contentType: contentType));
  }

  /// Queues a transport-level failure of [type].
  void enqueueFailure(DioExceptionType type) {
    _replies.add(_Reply.failure(type));
  }

  /// Queues a reply that never arrives, so the caller can cancel it.
  void enqueueHang() => _replies.add(_Reply.hang());

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    if (_replies.isEmpty) {
      throw StateError('No reply queued for ${options.path}');
    }
    final reply = _replies.removeAt(0);

    if (reply.hang) {
      // Mirror the real adapters: abandon the request when the token fires.
      if (cancelFuture != null) {
        await cancelFuture;
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
        );
      }
      return Completer<ResponseBody>().future;
    }

    final failureType = reply.failureType;
    if (failureType != null) {
      throw DioException(requestOptions: options, type: failureType);
    }

    return ResponseBody.fromString(
      reply.body!,
      reply.statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[reply.contentType],
      },
    );
  }

  @override
  void close({bool force = false}) => isClosed = true;
}

class _Reply {
  _Reply.body(this.body, this.statusCode, {this.contentType = Headers.jsonContentType})
      : failureType = null,
        hang = false;

  _Reply.failure(this.failureType)
      : body = null,
        statusCode = 200,
        contentType = Headers.jsonContentType,
        hang = false;

  _Reply.hang()
      : body = null,
        statusCode = 200,
        contentType = Headers.jsonContentType,
        failureType = null,
        hang = true;

  final String? body;
  final int statusCode;
  final String contentType;
  final DioExceptionType? failureType;
  final bool hang;
}

/// Builds one GIF object as GIPHY would return it.
///
/// [renditions] replaces the default `images` map wholesale, so a test can model
/// an asset that omits renditions.
Map<String, dynamic> gifJson(
  String id, {
  String title = 'A GIF',
  Map<String, dynamic>? renditions,
}) {
  return <String, dynamic>{
    'id': id,
    'title': title,
    'url': 'https://giphy.com/gifs/$id',
    'rating': 'g',
    'images': renditions ??
        <String, dynamic>{
          'original': renditionJson('https://media.giphy.com/$id/original.gif'),
          'fixed_height': renditionJson('https://media.giphy.com/$id/200.gif'),
          'preview_gif': renditionJson('https://media.giphy.com/$id/preview.gif'),
        },
  };
}

/// Builds one rendition object.
Map<String, dynamic> renditionJson(
  String url, {
  Object? width = '200',
  Object? height = '150',
  Object? size = '1024',
}) {
  return <String, dynamic>{
    'url': url,
    'width': width,
    'height': height,
    'size': size,
  };
}

/// Builds a paginated list response envelope.
Map<String, dynamic> listResponseJson({
  required int count,
  int totalCount = 1000,
  int offset = 0,
  String idPrefix = 'gif',
}) {
  return <String, dynamic>{
    'data': List<Map<String, dynamic>>.generate(
      count,
      (i) => gifJson('$idPrefix${offset + i}'),
    ),
    'pagination': <String, dynamic>{
      'total_count': totalCount,
      'count': count,
      'offset': offset,
    },
    'meta': <String, dynamic>{'status': 200, 'msg': 'OK'},
  };
}

/// Builds a domain entity directly, skipping the JSON layer.
GiphyGif gifEntity(String id, {String? title}) {
  final image = GiphyImage(
    url: 'https://media.giphy.com/$id.gif',
    width: '200',
    height: '150',
  );
  return GiphyGif(
    id: id,
    title: title ?? id,
    url: 'https://giphy.com/gifs/$id',
    images: GiphyImages(original: image, fixedHeight: image, preview: image),
    rating: 'g',
  );
}

/// Builds [count] entities whose ids continue from [offset].
List<GiphyGif> gifEntities(int count, {int offset = 0, String prefix = 'gif'}) {
  return List<GiphyGif>.generate(
    count,
    (i) => gifEntity('$prefix${offset + i}'),
  );
}

/// One request the fake repository received.
class RepositoryCall {
  /// Creates a record of a call.
  RepositoryCall({
    required this.endpoint,
    required this.limit,
    required this.offset,
    this.query,
    this.rating,
    this.cancelToken,
  });

  /// Which repository method was called, e.g. `searchGifs`.
  final String endpoint;

  /// Search term, or `null` for the trending endpoints.
  final String? query;

  /// Requested page size.
  final int limit;

  /// Requested offset.
  final int offset;

  /// Requested content rating.
  final GiphyRating? rating;

  /// Token the caller supplied, if any.
  final CancelToken? cancelToken;
}

/// A [GiphyRepository] whose responses the test completes by hand.
///
/// By default every call returns a future that stays pending until the test
/// completes it, which is what makes ordering-sensitive behaviour — a search
/// superseding an in-flight request — testable:
///
/// ```dart
/// final repository = FakeGiphyRepository();
/// final controller = GiphyPaginationController(repository: repository);
/// controller.loadTrending();          // call 0 pending
/// controller.search('cats');          // call 1 pending
/// repository.completeAt(0, count: 5); // must be discarded
/// repository.completeAt(1, count: 2);
/// ```
///
/// Set [autoRespond] for tests that only care about the end state.
class FakeGiphyRepository implements GiphyRepository {
  /// Creates a fake repository.
  FakeGiphyRepository({
    this.autoRespond = false,
    this.autoPageCount = 4,
    this.autoTotalCount = 1000,
  });

  /// Whether calls complete immediately instead of waiting for the test.
  bool autoRespond;

  /// Page size returned when [autoRespond] is set.
  int autoPageCount;

  /// `total_count` reported when [autoRespond] is set.
  int autoTotalCount;

  /// When set alongside [autoRespond], every call fails with this error.
  GiphyException? autoError;

  /// Whether cancelling a token fails the matching pending future, the way a
  /// real transport would.
  bool honourCancellation = false;

  /// Every call received, in order.
  final List<RepositoryCall> calls = <RepositoryCall>[];

  final List<Completer<GiphyResponseContainer<List<GiphyGif>>>?> _completers =
      <Completer<GiphyResponseContainer<List<GiphyGif>>>?>[];

  /// Whether [close] has been called.
  bool isClosed = false;

  /// Number of calls received so far.
  int get callCount => calls.length;

  /// The most recent call.
  RepositoryCall get lastCall => calls.last;

  Completer<GiphyResponseContainer<List<GiphyGif>>> _completerAt(int index) {
    final completer = _completers[index];
    if (completer == null) {
      throw StateError(
        'Call $index (${calls[index].endpoint}) is not a list request and '
        'cannot be completed by hand.',
      );
    }
    return completer;
  }

  /// Completes the call at [index] with [count] generated GIFs.
  ///
  /// Ids continue from the offset that call requested, so appended pages do not
  /// collide.
  void completeAt(int index, {required int count, int? totalCount}) {
    final call = calls[index];
    _completerAt(index).complete(
      GiphyResponseContainer<List<GiphyGif>>(
        data: gifEntities(count, offset: call.offset),
        pagination: GiphyPagination(
          totalCount: totalCount ?? autoTotalCount,
          count: count,
          offset: call.offset,
        ),
      ),
    );
  }

  /// Completes the most recent call.
  void completeLast({required int count, int? totalCount}) =>
      completeAt(calls.length - 1, count: count, totalCount: totalCount);

  /// Fails the call at [index].
  ///
  /// Takes any [Object] so tests can check that a non-Giphy error is wrapped
  /// rather than escaping.
  void failAt(int index, Object error) =>
      _completerAt(index).completeError(error);

  /// Fails the most recent call.
  void failLast(Object error) => failAt(calls.length - 1, error);

  Future<GiphyResponseContainer<List<GiphyGif>>> _record(
    String endpoint, {
    String? query,
    required int limit,
    required int offset,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) {
    calls.add(
      RepositoryCall(
        endpoint: endpoint,
        query: query,
        limit: limit,
        offset: offset,
        rating: rating,
        cancelToken: cancelToken,
      ),
    );

    final completer = Completer<GiphyResponseContainer<List<GiphyGif>>>();
    _completers.add(completer);

    if (honourCancellation && cancelToken != null) {
      unawaited(
        cancelToken.whenCancel.then((_) {
          if (!completer.isCompleted) {
            completer.completeError(const GiphyCancelledException());
          }
        }),
      );
    }

    if (autoRespond) {
      final error = autoError;
      if (error != null) {
        completer.completeError(error);
      } else {
        completer.complete(
          GiphyResponseContainer<List<GiphyGif>>(
            data: gifEntities(autoPageCount, offset: offset),
            pagination: GiphyPagination(
              totalCount: autoTotalCount,
              count: autoPageCount,
              offset: offset,
            ),
          ),
        );
      }
    }

    return completer.future;
  }

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> searchGifs({
    required String query,
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) =>
      _record(
        'searchGifs',
        query: query,
        limit: limit,
        offset: offset,
        rating: rating,
        cancelToken: cancelToken,
      );

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> trendingGifs({
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) =>
      _record(
        'trendingGifs',
        limit: limit,
        offset: offset,
        rating: rating,
        cancelToken: cancelToken,
      );

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> searchStickers({
    required String query,
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) =>
      _record(
        'searchStickers',
        query: query,
        limit: limit,
        offset: offset,
        rating: rating,
        cancelToken: cancelToken,
      );

  @override
  Future<GiphyResponseContainer<List<GiphyGif>>> trendingStickers({
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) =>
      _record(
        'trendingStickers',
        limit: limit,
        offset: offset,
        rating: rating,
        cancelToken: cancelToken,
      );

  @override
  Future<GiphyResponseContainer<GiphyGif>> randomGif({
    String? tag,
    GiphyRating? rating,
    CancelToken? cancelToken,
  }) async {
    calls.add(
      RepositoryCall(endpoint: 'randomGif', limit: 1, offset: 0, query: tag),
    );
    _completers.add(null);
    return GiphyResponseContainer<GiphyGif>(data: gifEntity('random'));
  }

  @override
  void close() => isClosed = true;
}

