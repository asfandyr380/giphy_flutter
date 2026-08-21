import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

import 'support/giphy_test_support.dart';

void main() {
  late FakeHttpAdapter adapter;
  late GiphyRepository repository;

  setUp(() {
    adapter = FakeHttpAdapter();
    repository = GiphyRepositoryImpl.withApiKey(
      'test-key',
      dio: Dio()..httpClientAdapter = adapter,
    );
  });

  group('withApiKey', () {
    test('produces a usable repository without hand-wiring a data source', () {
      // The data source was previously unexported, so consumers had no way to
      // construct this at all.
      expect(repository, isA<GiphyRepositoryImpl>());
    });
  });

  group('entity mapping', () {
    test('maps models onto domain entities', () async {
      adapter.enqueueJson(listResponseJson(count: 2, offset: 25));

      final result = await repository.trendingGifs(offset: 25);

      expect(result.data, hasLength(2));
      expect(result.data.first, isA<GiphyGif>());
      expect(result.data.first.id, 'gif25');
      expect(result.data.first.images.original.url, contains('original.gif'));
    });

    test('passes pagination through as a domain object', () async {
      adapter.enqueueJson(
        listResponseJson(count: 25, offset: 0, totalCount: 500),
      );

      final result = await repository.searchGifs(query: 'cats');

      expect(result.pagination, isA<GiphyPagination>());
      expect(result.pagination?.totalCount, 500);
      expect(result.pagination?.hasMore, isTrue);
    });

    test('returns a null pagination for the random endpoint', () async {
      adapter.enqueueJson(<String, dynamic>{'data': gifJson('solo')});

      final result = await repository.randomGif(tag: 'cats');

      expect(result.pagination, isNull);
      expect(result.data.id, 'solo');
    });
  });

  group('rating', () {
    test('sends the wire value of the enum, not its Dart name', () async {
      // GiphyRating.pg13 must go out as "pg-13".
      adapter.enqueueJson(listResponseJson(count: 1));

      await repository.searchGifs(query: 'cats', rating: GiphyRating.pg13);

      expect(adapter.lastRequest.queryParameters['rating'], 'pg-13');
    });

    test('omits the parameter entirely when no rating is set', () async {
      adapter.enqueueJson(listResponseJson(count: 1));

      await repository.trendingGifs();

      expect(
        adapter.lastRequest.queryParameters.containsKey('rating'),
        isFalse,
      );
    });

    test('every rating has a distinct wire value', () {
      final values = GiphyRating.values.map((r) => r.value).toSet();

      expect(values, hasLength(GiphyRating.values.length));
      expect(GiphyRating.g.value, 'g');
      expect(GiphyRating.pg13.value, 'pg-13');
    });
  });

  group('error propagation', () {
    test('surfaces exceptions from the data source unchanged', () async {
      adapter.enqueueJson(<String, dynamic>{}, statusCode: 401);

      await expectLater(
        repository.searchGifs(query: 'cats'),
        throwsA(isA<GiphyAuthException>()),
      );
    });
  });

  group('close', () {
    test('delegates to the data source, which closes the client', () {
      repository.close();

      expect(adapter.isClosed, isTrue);
    });
  });

  group('endpoint routing', () {
    test('stickers go to the sticker endpoints', () async {
      adapter
        ..enqueueJson(listResponseJson(count: 1))
        ..enqueueJson(listResponseJson(count: 1));

      await repository.searchStickers(query: 'cats');
      await repository.trendingStickers();

      expect(
        adapter.requests.map((r) => r.path),
        <String>['/stickers/search', '/stickers/trending'],
      );
    });
  });
}
