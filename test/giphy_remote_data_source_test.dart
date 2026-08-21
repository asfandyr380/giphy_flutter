import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

import 'support/giphy_test_support.dart';

void main() {
  late FakeHttpAdapter adapter;
  late GiphyRemoteDataSourceImpl dataSource;

  setUp(() {
    adapter = FakeHttpAdapter();
    dataSource = GiphyRemoteDataSourceImpl(
      apiKey: 'test-key',
      dio: Dio()..httpClientAdapter = adapter,
    );
  });

  Map<String, dynamic> lastQuery() => adapter.lastRequest.queryParameters;

  group('request construction', () {
    test('signs every request with the api key', () async {
      adapter.enqueueJson(listResponseJson(count: 1));

      await dataSource.trendingGifs();

      expect(lastQuery()['api_key'], 'test-key');
    });

    test('targets the documented paths', () async {
      adapter
        ..enqueueJson(listResponseJson(count: 1))
        ..enqueueJson(listResponseJson(count: 1))
        ..enqueueJson(listResponseJson(count: 1))
        ..enqueueJson(listResponseJson(count: 1))
        ..enqueueJson(<String, dynamic>{'data': gifJson('abc')});

      await dataSource.searchGifs(query: 'cats');
      await dataSource.trendingGifs();
      await dataSource.searchStickers(query: 'cats');
      await dataSource.trendingStickers();
      await dataSource.randomGif(tag: 'cats');

      expect(
        adapter.requests.map((r) => r.path),
        <String>[
          '/gifs/search',
          '/gifs/trending',
          '/stickers/search',
          '/stickers/trending',
          '/gifs/random',
        ],
      );
      expect(adapter.requests.first.baseUrl, GiphyRemoteDataSourceImpl.baseUrl);
    });

    test('clamps limit to the maximum GIPHY accepts', () async {
      adapter.enqueueJson(listResponseJson(count: 1));

      await dataSource.searchGifs(query: 'cats', limit: 500);

      expect(lastQuery()['limit'], GiphyRemoteDataSourceImpl.maxLimit);
    });

    test('clamps a non-positive limit up to one', () async {
      adapter.enqueueJson(listResponseJson(count: 1));

      await dataSource.searchGifs(query: 'cats', limit: 0);

      expect(lastQuery()['limit'], 1);
    });

    test('clamps offset to the ceiling instead of letting GIPHY 400', () async {
      adapter.enqueueJson(listResponseJson(count: 1));

      await dataSource.searchGifs(query: 'cats', offset: 99999);

      expect(lastQuery()['offset'], GiphyPagination.maxOffset);
    });

    test('omits optional parameters that were not supplied', () async {
      adapter.enqueueJson(listResponseJson(count: 1));

      await dataSource.trendingGifs();

      expect(lastQuery().containsKey('rating'), isFalse);
      expect(lastQuery().containsKey('q'), isFalse);
    });

    test('forwards the rating when supplied', () async {
      adapter.enqueueJson(listResponseJson(count: 1));

      await dataSource.searchGifs(query: 'cats', rating: 'pg-13');

      expect(lastQuery()['rating'], 'pg-13');
    });
  });

  group('response decoding', () {
    test('decodes a list payload', () async {
      adapter.enqueueJson(listResponseJson(count: 2, offset: 50));

      final response = await dataSource.trendingGifs();

      expect(response.data, hasLength(2));
      expect(response.data.first.id, 'gif50');
      expect(response.pagination?.offset, 50);
    });

    test('decodes a single-object payload', () async {
      adapter.enqueueJson(<String, dynamic>{'data': gifJson('solo')});

      final response = await dataSource.randomGif();

      expect(response.data.id, 'solo');
      expect(response.pagination, isNull);
    });
  });

  group('error translation', () {
    test('401 becomes an auth exception', () async {
      adapter.enqueueJson(<String, dynamic>{}, statusCode: 401);

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyAuthException>()),
      );
    });

    test('403 becomes an auth exception', () async {
      adapter.enqueueJson(<String, dynamic>{}, statusCode: 403);

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyAuthException>()),
      );
    });

    test('429 becomes a rate-limit exception', () async {
      adapter.enqueueJson(<String, dynamic>{}, statusCode: 429);

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyRateLimitException>()),
      );
    });

    test('5xx becomes a server exception', () async {
      adapter.enqueueJson(<String, dynamic>{}, statusCode: 503);

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyServerException>()),
      );
    });

    test('other status codes carry the code through', () async {
      adapter.enqueueJson(<String, dynamic>{}, statusCode: 400);

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(
          isA<GiphyNetworkException>()
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });

    test('a timeout becomes a network exception', () async {
      adapter.enqueueFailure(DioExceptionType.receiveTimeout);

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyNetworkException>()),
      );
    });

    test('a connection failure becomes a network exception', () async {
      adapter.enqueueFailure(DioExceptionType.connectionError);

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyNetworkException>()),
      );
    });

    test('a cancelled request becomes a cancelled exception', () async {
      // Identified by exception type, not by matching on a message string.
      adapter.enqueueHang();
      final cancelToken = CancelToken();

      final future = dataSource.trendingGifs(cancelToken: cancelToken);
      cancelToken.cancel('superseded');

      await expectLater(future, throwsA(isA<GiphyCancelledException>()));
    });

    test('reports meta.status errors returned with HTTP 200', () async {
      // GIPHY answers some failures with a 200 and an error in the meta block.
      adapter.enqueueJson(<String, dynamic>{
        'data': <Object>[],
        'meta': <String, dynamic>{
          'status': 403,
          'msg': 'Forbidden',
        },
      });

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyAuthException>()),
      );
    });

    test('passes through a healthy meta block', () async {
      adapter.enqueueJson(listResponseJson(count: 1));

      await expectLater(dataSource.trendingGifs(), completes);
    });

    test('malformed json becomes a parse exception, not a TypeError', () async {
      // Decoding used to happen outside the try, so this escaped the package's
      // exception hierarchy.
      adapter.enqueueRaw('not json at all');

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyParseException>()),
      );
    });

    test('a non-object body becomes a parse exception', () async {
      adapter.enqueueJson(<Object>['unexpected']);

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyParseException>()),
      );
    });

    test('an unusable gif record becomes a parse exception', () async {
      adapter.enqueueJson(<String, dynamic>{
        'data': <Object>[gifJson('abc')..remove('images')],
      });

      await expectLater(
        dataSource.trendingGifs(),
        throwsA(isA<GiphyParseException>()),
      );
    });
  });

  test('close shuts down the underlying client', () {
    dataSource.close();

    expect(adapter.isClosed, isTrue);
  });
}
