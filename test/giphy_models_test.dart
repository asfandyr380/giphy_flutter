import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

import 'support/giphy_test_support.dart';

void main() {
  group('GiphyImageModel', () {
    test('parses a rendition and exposes numeric dimensions', () {
      final image = GiphyImageModel.fromJson(
        renditionJson('https://example.com/a.gif', width: '480', height: '270'),
      );

      expect(image.url, 'https://example.com/a.gif');
      expect(image.widthAsInt, 480);
      expect(image.heightAsInt, 270);
    });

    test('coerces numeric dimensions that GIPHY sends unquoted', () {
      final image = GiphyImageModel.fromJson(
        renditionJson('https://example.com/a.gif', width: 480, height: 270),
      );

      expect(image.width, '480');
      expect(image.widthAsInt, 480);
    });

    test('reports null rather than throwing for unparseable dimensions', () {
      final image = GiphyImageModel.fromJson(
        renditionJson('https://example.com/a.gif', width: '', height: 'tall'),
      );

      expect(image.width, isNull);
      expect(image.heightAsInt, isNull);
    });

    test('rejects a rendition with no url', () {
      expect(
        () => GiphyImageModel.fromJson(<String, dynamic>{'width': '100'}),
        throwsA(isA<GiphyParseException>()),
      );
    });
  });

  group('GiphyImagesModel', () {
    test('parses the happy path', () {
      final images = GiphyImagesModel.fromJson(
        gifJson('abc')['images'] as Map<String, dynamic>,
      );

      expect(images.original.url, contains('original.gif'));
      expect(images.fixedHeight.url, contains('200.gif'));
      expect(images.preview.url, contains('preview.gif'));
    });

    test('falls back when preview_gif is absent', () {
      // Stickers routinely omit preview_gif; this used to throw and lose the
      // whole page of results.
      final images = GiphyImagesModel.fromJson(<String, dynamic>{
        'original': renditionJson('https://example.com/original.gif'),
        'fixed_height': renditionJson('https://example.com/200.gif'),
      });

      expect(images.preview.url, 'https://example.com/200.gif');
    });

    test('falls back to original when only original is present', () {
      final images = GiphyImagesModel.fromJson(<String, dynamic>{
        'original': renditionJson('https://example.com/original.gif'),
      });

      expect(images.fixedHeight.url, 'https://example.com/original.gif');
      expect(images.preview.url, 'https://example.com/original.gif');
    });

    test('skips renditions that carry no url', () {
      // mp4-only renditions have no `url` key, so presence alone is not enough.
      final images = GiphyImagesModel.fromJson(<String, dynamic>{
        'original': <String, dynamic>{
          'mp4': 'https://example.com/original.mp4',
        },
        'downsized': renditionJson('https://example.com/downsized.gif'),
      });

      expect(images.original.url, 'https://example.com/downsized.gif');
    });

    test('throws when no rendition is usable', () {
      expect(
        () => GiphyImagesModel.fromJson(<String, dynamic>{
          'original': <String, dynamic>{'mp4': 'https://example.com/a.mp4'},
        }),
        throwsA(isA<GiphyParseException>()),
      );
    });
  });

  group('GiphyGifModel', () {
    test('parses a full record', () {
      final gif = GiphyGifModel.fromJson(gifJson('abc', title: 'Cat'));

      expect(gif.id, 'abc');
      expect(gif.title, 'Cat');
      expect(gif.rating, 'g');
      expect(gif.url, 'https://giphy.com/gifs/abc');
    });

    test('defaults a missing title to an empty string', () {
      final json = gifJson('abc')..remove('title');

      expect(GiphyGifModel.fromJson(json).title, isEmpty);
    });

    test('throws when id is missing or empty', () {
      expect(
        () => GiphyGifModel.fromJson(gifJson('abc')..remove('id')),
        throwsA(isA<GiphyParseException>()),
      );
      expect(
        () => GiphyGifModel.fromJson(gifJson('')),
        throwsA(isA<GiphyParseException>()),
      );
    });

    test('throws when images is missing', () {
      expect(
        () => GiphyGifModel.fromJson(gifJson('abc')..remove('images')),
        throwsA(isA<GiphyParseException>()),
      );
    });

    test('toJson encodes deeply, so jsonEncode succeeds', () {
      // toJson used to return nested model objects, which jsonEncode rejects.
      final gif = GiphyGifModel.fromJson(gifJson('abc'));

      expect(() => jsonEncode(gif.toJson()), returnsNormally);

      final images = gif.toJson()['images'];
      expect(images, isA<Map<String, dynamic>>());
      expect((images as Map<String, dynamic>)['original'], isA<Map<String, dynamic>>());
    });

    test('round-trips through toJson', () {
      final original = GiphyGifModel.fromJson(gifJson('abc', title: 'Cat'));
      final reparsed = GiphyGifModel.fromJson(original.toJson());

      expect(reparsed, original);
    });
  });

  group('GiphyResponse', () {
    test('decodes a list envelope with pagination', () {
      final response = GiphyResponse<List<GiphyGifModel>>.fromJson(
        listResponseJson(count: 3, offset: 25),
        GiphyResponse.gifListFromJson,
      );

      expect(response.data, hasLength(3));
      expect(response.pagination?.offset, 25);
      expect(response.pagination?.count, 3);
    });

    test('tolerates a missing pagination block', () {
      final response = GiphyResponse<GiphyGifModel>.fromJson(
        <String, dynamic>{'data': gifJson('abc')},
        GiphyResponse.gifFromJson,
      );

      expect(response.pagination, isNull);
      expect(response.data.id, 'abc');
    });

    test('throws when the data field is absent', () {
      expect(
        () => GiphyResponse<List<GiphyGifModel>>.fromJson(
          <String, dynamic>{'pagination': <String, dynamic>{}},
          GiphyResponse.gifListFromJson,
        ),
        throwsA(isA<GiphyParseException>()),
      );
    });

    test('throws when data has the wrong shape for the decoder', () {
      expect(
        () => GiphyResponse.gifListFromJson(<String, dynamic>{'id': 'abc'}),
        throwsA(isA<GiphyParseException>()),
      );
      expect(
        () => GiphyResponse.gifFromJson(<Object>[]),
        throwsA(isA<GiphyParseException>()),
      );
    });
  });

  group('GiphyPagination.hasMore', () {
    test('is true mid-catalogue', () {
      const pagination =
          GiphyPagination(totalCount: 500, count: 25, offset: 0);

      expect(pagination.hasMore, isTrue);
    });

    test('is false once the reported total is reached', () {
      const pagination =
          GiphyPagination(totalCount: 50, count: 25, offset: 25);

      expect(pagination.hasMore, isFalse);
    });

    test('stops at GIPHY\'s hard offset ceiling even when total_count is bigger',
        () {
      // GIPHY rejects offsets above 4999 with a 400, whatever total_count says.
      const pagination = GiphyPagination(
        totalCount: 100000,
        count: 25,
        offset: 4990,
      );

      expect(pagination.offset + pagination.count, greaterThan(4999));
      expect(pagination.hasMore, isFalse);
    });

    test('allows the page that lands exactly on the ceiling', () {
      const pagination = GiphyPagination(
        totalCount: 100000,
        count: 25,
        offset: 4974,
      );

      expect(pagination.offset + pagination.count, GiphyPagination.maxOffset);
      expect(pagination.hasMore, isTrue);
    });
  });
}
