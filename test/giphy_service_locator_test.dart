import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

import 'support/giphy_test_support.dart';

void main() {
  late GiphyServiceLocator locator;

  setUp(() {
    locator = GiphyServiceLocator.instance;
    locator.clear();
  });

  tearDown(() => locator.clear());

  group('identity', () {
    test('the factory and the getter return the same instance', () {
      expect(GiphyServiceLocator(), same(GiphyServiceLocator.instance));
    });
  });

  group('caching', () {
    test('reuses one graph per api key', () {
      final first = locator.acquire('key-a');
      final second = locator.acquire('key-a');

      expect(second, same(first));
      expect(locator.cachedKeyCount, 1);
      expect(locator.holderCount('key-a'), 2);
    });

    test('keeps distinct graphs for distinct keys', () {
      final a = locator.acquire('key-a');
      final b = locator.acquire('key-b');

      expect(a, isNot(same(b)));
      expect(locator.cachedKeyCount, 2);
    });

    test('wires every use case onto the same repository', () {
      final repository = FakeGiphyRepository();
      locator.register('key-a', GiphyDependencies.fromRepository(repository));

      final deps = locator.acquire('key-a');

      expect(deps.repository, same(repository));
      expect(deps.searchGifsUseCase.repository, same(repository));
      expect(deps.getTrendingGifsUseCase.repository, same(repository));
      expect(deps.getTrendingStickersUseCase.repository, same(repository));
      expect(deps.searchStickersUseCase.repository, same(repository));
    });
  });

  group('reference counting', () {
    test('the last release closes and evicts the graph', () {
      final repository = FakeGiphyRepository();
      locator.register('key-a', GiphyDependencies.fromRepository(repository));

      locator
        ..acquire('key-a')
        ..acquire('key-a');

      locator.release('key-a');

      expect(repository.isClosed, isFalse, reason: 'one holder remains');
      expect(locator.cachedKeyCount, 1);

      locator.release('key-a');

      expect(repository.isClosed, isTrue);
      expect(locator.cachedKeyCount, 0);
      expect(locator.holderCount('key-a'), 0);
    });

    test('releasing an unknown key does nothing', () {
      expect(() => locator.release('never-acquired'), returnsNormally);
      expect(locator.cachedKeyCount, 0);
    });

    test('acquiring again after eviction builds a fresh graph', () {
      final repository = FakeGiphyRepository();
      locator.register('key-a', GiphyDependencies.fromRepository(repository));

      final first = locator.acquire('key-a');
      locator.release('key-a');

      // The registration was consumed with the graph, so this rebuilds against
      // the live API rather than resurrecting the closed fake.
      final second = locator.acquire('key-a');

      expect(second, isNot(same(first)));
      expect(second.repository, isNot(same(repository)));
    });
  });

  group('register', () {
    test('replaces an unused graph and closes the old one', () {
      final first = FakeGiphyRepository();
      final second = FakeGiphyRepository();

      locator
        ..register('key-a', GiphyDependencies.fromRepository(first))
        ..register('key-a', GiphyDependencies.fromRepository(second));

      expect(first.isClosed, isTrue);
      expect(locator.acquire('key-a').repository, same(second));
    });

    test('refuses to replace a graph that is in use', () {
      locator.register(
        'key-a',
        GiphyDependencies.fromRepository(FakeGiphyRepository()),
      );
      locator.acquire('key-a');

      expect(
        () => locator.register(
          'key-a',
          GiphyDependencies.fromRepository(FakeGiphyRepository()),
        ),
        throwsStateError,
      );
    });
  });

  group('clear', () {
    test('closes every graph regardless of holders', () {
      final a = FakeGiphyRepository();
      final b = FakeGiphyRepository();

      locator
        ..register('key-a', GiphyDependencies.fromRepository(a))
        ..register('key-b', GiphyDependencies.fromRepository(b))
        ..acquire('key-a');

      locator.clear();

      expect(a.isClosed, isTrue);
      expect(b.isClosed, isTrue);
      expect(locator.cachedKeyCount, 0);
    });
  });
}
