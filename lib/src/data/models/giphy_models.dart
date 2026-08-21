import 'package:giphy_flutter/src/core/error/giphy_exceptions.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';

/// Data-layer representation of [GiphyGif] that knows how to read and write
/// GIPHY's JSON shape.
///
/// Mapping is written by hand rather than generated so that missing or
/// malformed fields raise a [GiphyParseException] with useful context, and so
/// that absent renditions degrade gracefully instead of throwing.
class GiphyGifModel extends GiphyGif {
  /// Creates a model. Prefer [GiphyGifModel.fromJson] when decoding a response.
  const GiphyGifModel({
    required super.id,
    required super.title,
    super.url,
    required GiphyImagesModel super.images,
    super.rating,
  });

  /// Decodes a single GIF object from GIPHY's `data` payload.
  ///
  /// Throws [GiphyParseException] when `id` or `images` are unusable.
  factory GiphyGifModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const GiphyParseException(
        'GIF record is missing a usable "id" field.',
      );
    }

    final images = json['images'];
    if (images is! Map<dynamic, dynamic>) {
      throw GiphyParseException('GIF "$id" is missing its "images" object.');
    }

    return GiphyGifModel(
      id: id,
      title: json['title'] is String ? json['title'] as String : '',
      url: json['url'] is String ? json['url'] as String : null,
      images: GiphyImagesModel.fromJson(Map<String, dynamic>.from(images)),
      rating: json['rating'] is String ? json['rating'] as String : null,
    );
  }

  /// The images of this GIF, narrowed to the data-layer type.
  GiphyImagesModel get imagesModel => images as GiphyImagesModel;

  /// Encodes this model back to GIPHY's JSON shape.
  ///
  /// The result contains only JSON-primitive values, so it can be passed
  /// straight to `jsonEncode`.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'url': url,
    'rating': rating,
    'images': imagesModel.toJson(),
  };
}

/// Data-layer representation of [GiphyImages].
class GiphyImagesModel extends GiphyImages {
  /// Creates a model. Prefer [GiphyImagesModel.fromJson] when decoding.
  const GiphyImagesModel({
    required GiphyImageModel super.original,
    required GiphyImageModel super.fixedHeight,
    required GiphyImageModel super.preview,
  });

  /// Renditions tried for [GiphyImages.original], best first.
  static const List<String> _originalKeys = [
    'original',
    'downsized_large',
    'downsized',
    'fixed_height',
    'fixed_width',
  ];

  /// Renditions tried for [GiphyImages.fixedHeight], best first.
  static const List<String> _fixedHeightKeys = [
    'fixed_height',
    'fixed_width',
    'downsized',
    'original',
  ];

  /// Renditions tried for [GiphyImages.preview], best first.
  static const List<String> _previewKeys = [
    'preview_gif',
    'fixed_height_small',
    'fixed_width_small',
    'downsized_small',
    'fixed_height',
    'original',
  ];

  /// Decodes GIPHY's `images` object.
  ///
  /// GIPHY does not guarantee any particular rendition is present — stickers in
  /// particular often omit `preview_gif`. Each slot therefore falls back
  /// through a list of alternatives, and only a payload with no usable
  /// rendition at all throws [GiphyParseException].
  factory GiphyImagesModel.fromJson(Map<String, dynamic> json) {
    final original = _firstUsable(json, _originalKeys);
    if (original == null) {
      throw const GiphyParseException(
        'GIF "images" object contains no rendition with a usable URL.',
      );
    }

    final fixedHeight = _firstUsable(json, _fixedHeightKeys) ?? original;
    final preview = _firstUsable(json, _previewKeys) ?? fixedHeight;

    return GiphyImagesModel(
      original: original,
      fixedHeight: fixedHeight,
      preview: preview,
    );
  }

  /// Returns the first rendition in [keys] that exists and carries a non-empty
  /// `url`, or `null` when none qualifies.
  ///
  /// Renditions that only offer `mp4`/`webp` variants have no `url` and are
  /// skipped, which is why presence alone is not enough to accept a key.
  static GiphyImageModel? _firstUsable(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final candidate = json[key];
      if (candidate is! Map<dynamic, dynamic>) continue;
      final url = candidate['url'];
      if (url is! String || url.isEmpty) continue;
      return GiphyImageModel.fromJson(Map<String, dynamic>.from(candidate));
    }
    return null;
  }

  /// Encodes this model back to GIPHY's JSON shape.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'original': (original as GiphyImageModel).toJson(),
    'fixed_height': (fixedHeight as GiphyImageModel).toJson(),
    'preview_gif': (preview as GiphyImageModel).toJson(),
  };
}

/// Data-layer representation of [GiphyImage].
class GiphyImageModel extends GiphyImage {
  /// Creates a model. Prefer [GiphyImageModel.fromJson] when decoding.
  const GiphyImageModel({
    required super.url,
    super.width,
    super.height,
    super.size,
  });

  /// Decodes a single rendition.
  ///
  /// Numeric fields are coerced to strings because GIPHY is inconsistent about
  /// whether it sends them as strings or numbers.
  factory GiphyImageModel.fromJson(Map<String, dynamic> json) {
    final url = json['url'];
    if (url is! String || url.isEmpty) {
      throw const GiphyParseException(
        'Image rendition is missing a usable "url".',
      );
    }
    return GiphyImageModel(
      url: url,
      width: _asStringOrNull(json['width']),
      height: _asStringOrNull(json['height']),
      size: _asStringOrNull(json['size']),
    );
  }

  static String? _asStringOrNull(Object? value) => switch (value) {
    null => null,
    String s => s.isEmpty ? null : s,
    num n => n.toString(),
    _ => null,
  };

  /// Encodes this rendition back to GIPHY's JSON shape.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'url': url,
    'width': width,
    'height': height,
    'size': size,
  };
}

/// Data-layer representation of [GiphyPagination].
class GiphyPaginationModel extends GiphyPagination {
  /// Creates a model. Prefer [GiphyPaginationModel.fromJson] when decoding.
  const GiphyPaginationModel({
    required super.totalCount,
    required super.count,
    required super.offset,
  });

  /// Decodes GIPHY's `pagination` object, defaulting absent counters to zero.
  factory GiphyPaginationModel.fromJson(Map<String, dynamic> json) =>
      GiphyPaginationModel(
        totalCount: _asInt(json['total_count']),
        count: _asInt(json['count']),
        offset: _asInt(json['offset']),
      );

  static int _asInt(Object? value) => switch (value) {
    num n => n.toInt(),
    String s => int.tryParse(s) ?? 0,
    _ => 0,
  };

  /// Encodes this metadata back to GIPHY's JSON shape.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'total_count': totalCount,
    'count': count,
    'offset': offset,
  };
}

/// Envelope wrapping every GIPHY response: a `data` payload plus optional
/// `pagination` and `meta` blocks.
class GiphyResponse<T> {
  /// The decoded `data` payload.
  final T data;

  /// Paging metadata, present on list endpoints only.
  final GiphyPaginationModel? pagination;

  /// Creates a response envelope.
  const GiphyResponse({required this.data, this.pagination});

  /// Decodes an envelope, delegating the `data` block to [fromJsonT].
  ///
  /// Throws [GiphyParseException] when `data` is absent.
  factory GiphyResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) {
    if (!json.containsKey('data')) {
      throw const GiphyParseException(
        'Response envelope is missing its "data" field.',
      );
    }

    final pagination = json['pagination'];
    return GiphyResponse<T>(
      data: fromJsonT(json['data']),
      pagination: pagination is Map<dynamic, dynamic>
          ? GiphyPaginationModel.fromJson(Map<String, dynamic>.from(pagination))
          : null,
    );
  }

  /// Decodes a `data` block that GIPHY sends as a list of GIF objects.
  static List<GiphyGifModel> gifListFromJson(Object? json) {
    if (json is! List<dynamic>) {
      throw const GiphyParseException(
        'Expected "data" to be a list of GIF objects.',
      );
    }
    return json
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => GiphyGifModel.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  /// Decodes a `data` block that GIPHY sends as a single GIF object.
  static GiphyGifModel gifFromJson(Object? json) {
    if (json is! Map<dynamic, dynamic>) {
      throw const GiphyParseException(
        'Expected "data" to be a single GIF object.',
      );
    }
    return GiphyGifModel.fromJson(Map<String, dynamic>.from(json));
  }
}
