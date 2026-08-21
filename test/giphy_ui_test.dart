import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

import 'support/giphy_test_support.dart';

void main() {
  const apiKey = 'test-key';

  /// Directory handed to `path_provider` so `cached_network_image` can
  /// initialise its cache without a real plugin behind it.
  late Directory tempDir;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = Directory.systemTemp.createTempSync('giphy_flutter_test');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tempDir.path,
    );
  });

  tearDownAll(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  late FakeGiphyRepository repository;

  setUp(() {
    repository = FakeGiphyRepository();
    // Route the sheet's dependencies at our fake instead of GIPHY, so no test
    // here depends on the network.
    GiphyServiceLocator.instance
      ..clear()
      ..register(apiKey, GiphyDependencies.fromRepository(repository));
  });

  tearDown(() => GiphyServiceLocator.instance.clear());

  Future<void> pumpSheet(
    WidgetTester tester, {
    bool showTypeSelector = false,
    GiphyTheme theme = GiphyTheme.dark,
    Duration searchDebounce = const Duration(milliseconds: 300),
    GiphyLabels labels = const GiphyLabels(),
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GiphyBottomSheet(
            apiKey: apiKey,
            showTypeSelector: showTypeSelector,
            theme: theme,
            searchDebounce: searchDebounce,
            labels: labels,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('initial load', () {
    testWidgets('requests trending content on mount', (tester) async {
      await pumpSheet(tester);

      expect(repository.callCount, 1);
      expect(repository.lastCall.endpoint, 'trendingGifs');

      repository.completeLast(count: 0);
      await tester.pump();
    });

    testWidgets('shows a spinner while the first page is in flight',
        (tester) async {
      await pumpSheet(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repository.completeLast(count: 0);
      await tester.pump();
    });

    testWidgets('shows the empty state when nothing comes back',
        (tester) async {
      await pumpSheet(tester);

      repository.completeLast(count: 0);
      await tester.pump();

      expect(find.text('No results found'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('search', () {
    testWidgets('waits for the debounce before querying', (tester) async {
      await pumpSheet(tester, searchDebounce: const Duration(milliseconds: 300));
      repository.completeLast(count: 0);
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'cats');
      await tester.pump(const Duration(milliseconds: 100));

      expect(repository.callCount, 1, reason: 'still inside the debounce');

      await tester.pump(const Duration(milliseconds: 250));

      expect(repository.callCount, 2);
      expect(repository.lastCall.endpoint, 'searchGifs');
      expect(repository.lastCall.query, 'cats');

      repository.completeLast(count: 0);
      await tester.pump();
    });

    testWidgets('collapses rapid keystrokes into one request', (tester) async {
      await pumpSheet(tester);
      repository.completeLast(count: 0);
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'c');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.enterText(find.byType(TextField), 'ca');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.enterText(find.byType(TextField), 'cat');
      await tester.pump(const Duration(milliseconds: 400));

      expect(repository.callCount, 2);
      expect(repository.lastCall.query, 'cat');

      repository.completeLast(count: 0);
      await tester.pump();
    });

    testWidgets('does not fire a pending search after dismissal',
        (tester) async {
      // The debounce timer used to survive dispose and hit a torn-down
      // controller.
      await pumpSheet(tester);
      repository.completeLast(count: 0);
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'cats');
      await tester.pump(const Duration(milliseconds: 50));

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pump(const Duration(milliseconds: 500));

      expect(repository.callCount, 1);
    });
  });

  group('type selector', () {
    testWidgets('is hidden unless requested', (tester) async {
      await pumpSheet(tester);
      repository.completeLast(count: 0);
      await tester.pump();

      expect(find.text('Stickers'), findsNothing);
    });

    testWidgets('switching to stickers re-queries the sticker endpoint',
        (tester) async {
      await pumpSheet(tester, showTypeSelector: true);
      repository.completeLast(count: 0);
      await tester.pump();

      await tester.tap(find.text('Stickers'));
      await tester.pump();

      expect(repository.lastCall.endpoint, 'trendingStickers');

      repository.completeLast(count: 0);
      await tester.pump();
    });
  });

  group('errors', () {
    testWidgets('shows the message and a retry action', (tester) async {
      await pumpSheet(tester);

      repository.failLast(const GiphyRateLimitException());
      await tester.pump();

      expect(find.textContaining('Rate limit'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('retry issues a fresh request', (tester) async {
      await pumpSheet(tester);
      repository.failLast(const GiphyServerException());
      await tester.pump();

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(repository.callCount, 2);

      repository.completeLast(count: 0);
      await tester.pump();
    });

    testWidgets('an auth failure explains the api key', (tester) async {
      await pumpSheet(tester);

      repository.failLast(const GiphyAuthException());
      await tester.pump();

      expect(find.textContaining('API Key'), findsOneWidget);
    });
  });

  group('attribution', () {
    testWidgets('is always present', (tester) async {
      await pumpSheet(tester);
      repository.completeLast(count: 0);
      await tester.pump();

      expect(find.text('Powered by GIPHY'), findsOneWidget);
    });

    testWidgets('is legible on the light theme', (tester) async {
      // Hardcoded white text made this invisible on a light background.
      await pumpSheet(tester, theme: GiphyTheme.light);
      repository.completeLast(count: 0);
      await tester.pump();

      final text = tester.widget<Text>(find.text('Powered by GIPHY'));

      expect(text.style?.color, isNot(Colors.white));
      expect(text.style?.color, GiphyTheme.light.attributionStyle.color);
    });
  });

  group('labels', () {
    testWidgets('are used instead of the English defaults', (tester) async {
      await pumpSheet(
        tester,
        showTypeSelector: true,
        labels: const GiphyLabels(
          searchHint: 'GIPHY durchsuchen',
          noResults: 'Keine Ergebnisse',
          gifs: 'GIFs',
          stickers: 'Sticker',
          attribution: 'Bereitgestellt von GIPHY',
        ),
      );

      repository.completeLast(count: 0);
      await tester.pump();

      expect(find.text('GIPHY durchsuchen'), findsOneWidget);
      expect(find.text('Keine Ergebnisse'), findsOneWidget);
      expect(find.text('Sticker'), findsOneWidget);
      expect(find.text('Bereitgestellt von GIPHY'), findsOneWidget);
    });
  });

  group('dependency lifecycle', () {
    testWidgets('holds the locator entry while mounted and frees it after',
        (tester) async {
      await pumpSheet(tester);
      repository.completeLast(count: 0);
      await tester.pump();

      expect(GiphyServiceLocator.instance.holderCount(apiKey), 1);

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pump();

      expect(GiphyServiceLocator.instance.holderCount(apiKey), 0);
      expect(repository.isClosed, isTrue);
    });
  });

  group('selection', () {
    testWidgets('open completes with the tapped gif', (tester) async {
      GiphyGif? selected;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selected = await GiphyBottomSheet.open(
                    context,
                    apiKey: apiKey,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      repository.completeLast(count: 4);
      await tester.pump();

      // Matched through the tile's own Semantics label, which is the accessible
      // name a screen reader would announce.
      final tile = find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == 'gif0',
      );
      expect(tile, findsOneWidget);

      await tester.tap(tile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(selected?.id, 'gif0');

      // Thumbnails cannot be fetched in a test environment, and image loading is
      // not what this test is about, so discard anything the image provider
      // reported while the grid was on screen.
      tester.takeException();
    });
  });
}
