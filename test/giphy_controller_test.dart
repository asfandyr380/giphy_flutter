import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

import 'support/giphy_test_support.dart';

void main() {
  late FakeGiphyRepository repository;
  late GiphyPaginationController controller;

  setUp(() {
    repository = FakeGiphyRepository();
    controller = GiphyPaginationController(
      repository: repository,
      pageSize: 10,
    );
  });

  tearDown(() => controller.dispose());

  group('initial state', () {
    test('starts empty and idle', () {
      expect(controller.gifs, isEmpty);
      expect(controller.isLoading, isFalse);
      expect(controller.error, isNull);
      expect(controller.hasMore, isTrue);
      expect(controller.query, isNull);
      expect(controller.type, GiphyType.gif);
      expect(controller.isEmpty, isTrue);
    });

    test('clamps page size to the range GIPHY accepts', () {
      final tooLarge = GiphyPaginationController(
        repository: repository,
        pageSize: 500,
      );
      final tooSmall = GiphyPaginationController(
        repository: repository,
        pageSize: 0,
      );

      expect(tooLarge.pageSize, GiphyPaginationController.maxPageSize);
      expect(tooSmall.pageSize, 1);

      tooLarge.dispose();
      tooSmall.dispose();
    });
  });

  group('loading a page', () {
    test('reports loading, then results', () async {
      final future = controller.loadTrending();
      expect(controller.isLoading, isTrue);

      repository.completeLast(count: 10);
      await future;

      expect(controller.isLoading, isFalse);
      expect(controller.gifs, hasLength(10));
      expect(controller.gifs.first.id, 'gif0');
      expect(repository.lastCall.endpoint, 'trendingGifs');
      expect(repository.lastCall.limit, 10);
      expect(repository.lastCall.offset, 0);
    });

    test('notifies once per state transition', () async {
      var notifications = 0;
      controller.addListener(() => notifications++);

      final future = controller.loadTrending();
      expect(notifications, 1, reason: 'clearing and loading is one transition');

      repository.completeLast(count: 10);
      await future;

      expect(notifications, 2);
    });

    test('appends the next page at the new offset', () async {
      final first = controller.loadTrending();
      repository.completeLast(count: 10);
      await first;

      final second = controller.loadMore();
      expect(repository.lastCall.offset, 10);
      repository.completeLast(count: 10);
      await second;

      expect(controller.gifs, hasLength(20));
      expect(controller.gifs.last.id, 'gif19');
    });

    test('exposes an unmodifiable list', () async {
      final future = controller.loadTrending();
      repository.completeLast(count: 3);
      await future;

      expect(
        () => controller.gifs.add(gifEntity('intruder')),
        throwsUnsupportedError,
      );
    });

    test('keeps list identity stable across a loading notification', () async {
      final future = controller.loadTrending();
      repository.completeLast(count: 3);
      await future;

      final before = controller.gifs;
      final second = controller.loadMore();

      // The loading flag changed, but the results did not, so the list handed
      // out must be the same object.
      expect(controller.gifs, same(before));

      repository.completeLast(count: 3);
      await second;
    });
  });

  group('hasMore', () {
    test('is false once the reported total is exhausted', () async {
      final future = controller.loadTrending();
      repository.completeLast(count: 10, totalCount: 10);
      await future;

      expect(controller.hasMore, isFalse);
    });

    test('is false when a page comes back empty', () async {
      // GIPHY over-reports total_count on trending, so an empty page is the
      // real signal that the catalogue is exhausted.
      final future = controller.loadTrending();
      repository.completeLast(count: 0, totalCount: 100000);
      await future;

      expect(controller.hasMore, isFalse);
    });

    test('suppresses further requests once exhausted', () async {
      final future = controller.loadTrending();
      repository.completeLast(count: 10, totalCount: 10);
      await future;

      await controller.loadMore();

      expect(repository.callCount, 1);
    });
  });

  group('search supersedes an in-flight request', () {
    test('a search while loading is not dropped', () async {
      // The bug: loadMore returned early whenever a request was in flight, so a
      // query typed during the first load never reached GIPHY.
      final trending = controller.loadTrending();
      expect(controller.isLoading, isTrue);

      final search = controller.search('cats');

      expect(repository.callCount, 2);
      expect(repository.lastCall.endpoint, 'searchGifs');
      expect(repository.lastCall.query, 'cats');

      repository.completeAt(1, count: 3);
      await search;
      // The superseded request still resolves; it must not contribute.
      repository.completeAt(0, count: 10);
      await trending;

      expect(controller.gifs, hasLength(3));
      expect(controller.query, 'cats');
    });

    test('a stale response arriving first is discarded', () async {
      final trending = controller.loadTrending();
      final search = controller.search('cats');

      repository.completeAt(0, count: 10);
      await trending;

      // Nothing from the superseded trending call may be visible.
      expect(controller.gifs, isEmpty);
      expect(controller.isLoading, isTrue);

      repository.completeAt(1, count: 3);
      await search;

      expect(controller.gifs, hasLength(3));
      expect(controller.isLoading, isFalse);
    });

    test('a stale failure does not surface as an error', () async {
      final trending = controller.loadTrending();
      final search = controller.search('cats');

      repository.failAt(0, const GiphyServerException());
      await trending;

      expect(controller.error, isNull);

      repository.completeAt(1, count: 3);
      await search;

      expect(controller.error, isNull);
      expect(controller.gifs, hasLength(3));
    });

    test('the superseded request is cancelled', () async {
      final trending = controller.loadTrending();
      final token = repository.calls.first.cancelToken;

      final search = controller.search('cats');

      expect(token, isNotNull);
      expect(token!.isCancelled, isTrue);

      repository.completeAt(0, count: 10);
      repository.completeAt(1, count: 3);
      await Future.wait<void>(<Future<void>>[trending, search]);
    });

    test('a cancellation error is swallowed rather than shown', () async {
      repository.honourCancellation = true;

      final trending = controller.loadTrending();
      final search = controller.search('cats');

      await trending;
      expect(controller.error, isNull);

      repository.completeLast(count: 3);
      await search;

      expect(controller.error, isNull);
      expect(controller.gifs, hasLength(3));
    });

    test('switching type mid-request re-runs against the new endpoint',
        () async {
      final trending = controller.loadTrending();

      controller.setType(GiphyType.sticker);

      expect(controller.type, GiphyType.sticker);
      expect(repository.callCount, 2);
      expect(repository.lastCall.endpoint, 'trendingStickers');

      repository.completeAt(0, count: 10);
      await trending;
      repository.completeAt(1, count: 4);
      await pumpEventQueue();

      expect(controller.gifs, hasLength(4));
    });

    test('switching to the same type is a no-op', () async {
      final future = controller.loadTrending();
      repository.completeLast(count: 5);
      await future;

      controller.setType(GiphyType.gif);

      expect(repository.callCount, 1);
    });
  });

  group('search', () {
    test('trims the query', () async {
      final future = controller.search('  cats  ');
      repository.completeLast(count: 1);
      await future;

      expect(controller.query, 'cats');
      expect(repository.lastCall.query, 'cats');
    });

    test('falls back to trending for a blank query', () async {
      final future = controller.search('   ');
      repository.completeLast(count: 1);
      await future;

      expect(controller.query, isNull);
      expect(repository.lastCall.endpoint, 'trendingGifs');
    });

    test('resets the offset for a new query', () async {
      final first = controller.loadTrending();
      repository.completeLast(count: 10);
      await first;

      final second = controller.loadMore();
      repository.completeLast(count: 10);
      await second;

      final search = controller.search('cats');
      expect(repository.lastCall.offset, 0);

      repository.completeLast(count: 2);
      await search;

      expect(controller.gifs, hasLength(2));
    });

    test('routes to the sticker endpoint when browsing stickers', () async {
      controller.setType(GiphyType.sticker);
      repository.completeLast(count: 0);
      await pumpEventQueue();

      final future = controller.search('cats');
      repository.completeLast(count: 1);
      await future;

      expect(repository.lastCall.endpoint, 'searchStickers');
    });
  });

  group('errors', () {
    test('records the failure and stops loading', () async {
      final future = controller.loadTrending();
      repository.failLast(const GiphyRateLimitException());
      await future;

      expect(controller.error, isA<GiphyRateLimitException>());
      expect(controller.isLoading, isFalse);
      expect(controller.gifs, isEmpty);
    });

    test('wraps an error that is not a GiphyException', () async {
      final future = controller.loadTrending();
      repository.failLast(StateError('boom'));
      await future;

      expect(controller.error, isA<GiphyUnknownException>());
      expect(controller.error?.message, contains('boom'));
    });

    test('keeps already-loaded results when a later page fails', () async {
      final first = controller.loadTrending();
      repository.completeLast(count: 10);
      await first;

      final second = controller.loadMore();
      repository.failLast(const GiphyServerException());
      await second;

      expect(controller.gifs, hasLength(10));
      expect(controller.error, isA<GiphyServerException>());
    });

    test('retry restarts from scratch when nothing loaded', () async {
      final first = controller.loadTrending();
      repository.failLast(const GiphyServerException());
      await first;

      final retry = controller.retry();
      expect(repository.lastCall.offset, 0);

      repository.completeLast(count: 5);
      await retry;

      expect(controller.error, isNull);
      expect(controller.gifs, hasLength(5));
    });

    test('retry re-requests only the failed page when results exist', () async {
      final first = controller.loadTrending();
      repository.completeLast(count: 10);
      await first;

      final second = controller.loadMore();
      repository.failLast(const GiphyServerException());
      await second;

      final retry = controller.retry();
      expect(repository.lastCall.offset, 10);

      repository.completeLast(count: 10);
      await retry;

      expect(controller.gifs, hasLength(20));
      expect(controller.error, isNull);
    });

    test('an error clears when the next load starts', () async {
      final first = controller.loadTrending();
      repository.failLast(const GiphyServerException());
      await first;

      final second = controller.loadTrending();
      expect(controller.error, isNull);

      repository.completeLast(count: 1);
      await second;
    });
  });

  group('reset', () {
    test('clears results and lets loading start again', () async {
      final future = controller.loadTrending();
      repository.completeLast(count: 10);
      await future;

      controller.reset();

      expect(controller.gifs, isEmpty);
      expect(controller.hasMore, isTrue);
      expect(controller.isLoading, isFalse);

      final second = controller.loadTrending();
      expect(repository.lastCall.offset, 0);
      repository.completeLast(count: 5);
      await second;

      expect(controller.gifs, hasLength(5));
    });

    test('clearing the loading flag is what unblocks the next request', () {
      // reset() leaving _isLoading true was the mechanism behind the dropped
      // search: loadMore would bail out forever.
      controller.loadTrending();
      expect(controller.isLoading, isTrue);

      controller.reset();

      expect(controller.isLoading, isFalse);
    });
  });

  group('rating', () {
    test('is forwarded on every request', () async {
      final rated = GiphyPaginationController(
        repository: repository,
        rating: GiphyRating.pg13,
      );

      final future = rated.loadTrending();
      expect(repository.lastCall.rating, GiphyRating.pg13);

      repository.completeLast(count: 1);
      await future;
      rated.dispose();
    });
  });

  group('dispose', () {
    test('cancels the in-flight request and ignores its result', () async {
      final local = GiphyPaginationController(repository: repository);
      final future = local.loadTrending();
      final token = repository.lastCall.cancelToken;

      local.dispose();

      expect(token?.isCancelled, isTrue);

      // Completing afterwards must not touch the disposed controller.
      repository.completeLast(count: 5);
      await expectLater(future, completes);
    });

    test('refuses to start new work', () async {
      final local = GiphyPaginationController(repository: repository);
      local.dispose();

      await local.loadMore();

      expect(repository.callCount, 0);
    });
  });

  group('fromUseCases', () {
    test('accepts individually supplied use cases', () async {
      final local = GiphyPaginationController.fromUseCases(
        searchGifsUseCase: SearchGifsUseCase(repository),
        getTrendingGifsUseCase: GetTrendingGifsUseCase(repository),
        getTrendingStickersUseCase: GetTrendingStickersUseCase(repository),
        searchStickersUseCase: SearchStickersUseCase(repository),
        pageSize: 5,
      );

      final future = local.loadTrending();
      repository.completeLast(count: 5);
      await future;

      expect(local.gifs, hasLength(5));
      expect(repository.lastCall.limit, 5);
      local.dispose();
    });
  });
}
