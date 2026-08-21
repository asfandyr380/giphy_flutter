import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

void main() {
  group('GiphyException hierarchy', () {
    test('an exhaustive switch compiles without a default clause', () {
      // The value of sealing the hierarchy: adding a subtype later becomes a
      // compile error here rather than a silently unhandled case.
      String describe(GiphyException e) => switch (e) {
        GiphyNetworkException() => 'network',
        GiphyRateLimitException() => 'rate-limit',
        GiphyAuthException() => 'auth',
        GiphyServerException() => 'server',
        GiphyCancelledException() => 'cancelled',
        GiphyParseException() => 'parse',
        GiphyUnknownException() => 'unknown',
      };

      expect(describe(const GiphyAuthException()), 'auth');
      expect(describe(const GiphyNetworkException('x')), 'network');
      expect(describe(const GiphyParseException('x')), 'parse');
    });

    test('every subtype is an Exception with a message', () {
      final all = <GiphyException>[
        const GiphyNetworkException('down', statusCode: 500),
        const GiphyRateLimitException(),
        const GiphyAuthException(),
        const GiphyServerException(),
        const GiphyCancelledException(),
        const GiphyParseException('bad shape'),
        const GiphyUnknownException('mystery'),
      ];

      for (final e in all) {
        expect(e, isA<Exception>());
        expect(e.message, isNotEmpty);
        expect(e.toString(), contains(e.message));
        expect(e.toString(), contains(e.runtimeType.toString()));
      }
    });

    test('the network exception carries its status code', () {
      const e = GiphyNetworkException('teapot', statusCode: 418);

      expect(e.statusCode, 418);
    });

    test('no message leaks an api key', () {
      // Messages are shown to end users, so they must never echo credentials.
      const messages = <String>[
        'Rate limit exceeded. Please try again later.',
        'Invalid API Key.',
        'GIPHY server is currently unavailable.',
      ];

      expect(const GiphyRateLimitException().message, messages[0]);
      expect(const GiphyAuthException().message, messages[1]);
      expect(const GiphyServerException().message, messages[2]);
    });

    test('cancellation accepts an explanatory message', () {
      const e = GiphyCancelledException('superseded by a newer search');

      expect(e.message, 'superseded by a newer search');
    });
  });

  group('GiphyTheme', () {
    test('the light theme keeps the attribution legible', () {
      // It was previously hardcoded white, so it vanished on a light sheet.
      expect(GiphyTheme.light.backgroundColor, Colors.white);
      expect(GiphyTheme.light.attributionStyle.color, isNot(Colors.white));
      expect(GiphyTheme.light.attributionStyle.color, Colors.black54);
    });

    test('the dark theme keeps the attribution legible', () {
      expect(GiphyTheme.dark.attributionStyle.color, isNot(Colors.black));
      expect(GiphyTheme.dark.attributionStyle.color, Colors.white54);
    });

    test('copyWith replaces only the named fields', () {
      final derived = GiphyTheme.light.copyWith(
        loadingIndicatorColor: Colors.purple,
      );

      expect(derived.loadingIndicatorColor, Colors.purple);
      expect(derived.backgroundColor, GiphyTheme.light.backgroundColor);
      expect(derived.attributionStyle, GiphyTheme.light.attributionStyle);
    });

    test('copyWith with no arguments is an equal theme', () {
      expect(GiphyTheme.light.copyWith(), GiphyTheme.light);
    });

    test('compares by value', () {
      expect(const GiphyTheme(), GiphyTheme.dark);
      expect(const GiphyTheme().hashCode, GiphyTheme.dark.hashCode);
      expect(GiphyTheme.light, isNot(GiphyTheme.dark));
    });

    test('a changed field breaks equality', () {
      final derived = GiphyTheme.dark.copyWith(errorColor: Colors.orange);

      expect(derived, isNot(GiphyTheme.dark));
    });
  });

  group('GiphyLabels', () {
    test('defaults to English copy', () {
      const labels = GiphyLabels();

      expect(labels.searchHint, 'Search GIPHY');
      expect(labels.attribution, 'Powered by GIPHY');
      expect(labels.retry, 'Retry');
    });

    test('every label can be overridden', () {
      const labels = GiphyLabels(
        searchHint: 'a',
        noResults: 'b',
        retry: 'c',
        gifs: 'd',
        stickers: 'e',
        attribution: 'f',
        untitledGif: 'g',
      );

      expect(
        <String>[
          labels.searchHint,
          labels.noResults,
          labels.retry,
          labels.gifs,
          labels.stickers,
          labels.attribution,
          labels.untitledGif,
        ],
        <String>['a', 'b', 'c', 'd', 'e', 'f', 'g'],
      );
    });
  });
}
