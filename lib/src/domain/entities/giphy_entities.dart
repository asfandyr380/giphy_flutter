import 'package:equatable/equatable.dart';

/// GIPHY content rating, used to filter results to age-appropriate material.
///
/// See https://developers.giphy.com/docs/optional-settings/#rating.
enum GiphyRating {
  /// Suitable for all ages.
  g('g'),

  /// Parental guidance suggested.
  pg('pg'),

  /// Parents strongly cautioned.
  pg13('pg-13'),

  /// Restricted content.
  r('r');

  /// The literal value GIPHY expects in the `rating` query parameter.
  final String value;

  /// Associates each rating with the literal GIPHY expects.
  const GiphyRating(this.value);

  @override
  String toString() => value;
}

/// A single GIF (or sticker) returned by GIPHY.
class GiphyGif extends Equatable {
  /// GIPHY's unique identifier for this asset.
  final String id;

  /// Human-readable title. May be an empty string.
  final String title;

  /// Canonical giphy.com page for this asset, if provided.
  final String? url;

  /// The available renditions of this asset.
  final GiphyImages images;

  /// Content rating GIPHY assigned, e.g. `g` or `pg-13`. May be absent.
  final String? rating;

  /// Creates a GIF entity.
  const GiphyGif({
    required this.id,
    required this.title,
    this.url,
    required this.images,
    this.rating,
  });

  @override
  List<Object?> get props => [id, title, url, images, rating];
}

/// The subset of GIPHY renditions this package exposes.
///
/// GIPHY returns dozens of renditions per asset; these three cover the common
/// cases. All three are guaranteed non-null — when GIPHY omits one, parsing
/// falls back to the closest available rendition rather than failing.
class GiphyImages extends Equatable {
  /// Full-size rendition. Use this for the final, selected asset.
  final GiphyImage original;

  /// Height-constrained rendition (200px tall). Good default for grids.
  final GiphyImage fixedHeight;

  /// Small, low-cost rendition suitable for placeholders and previews.
  final GiphyImage preview;

  /// Creates an image set.
  const GiphyImages({
    required this.original,
    required this.fixedHeight,
    required this.preview,
  });

  @override
  List<Object?> get props => [original, fixedHeight, preview];
}

/// A single rendition of a GIF: a URL plus its reported dimensions.
class GiphyImage extends Equatable {
  /// Direct URL to the asset.
  final String url;

  /// Width in pixels. GIPHY reports this as a string.
  final String? width;

  /// Height in pixels. GIPHY reports this as a string.
  final String? height;

  /// File size in bytes. GIPHY reports this as a string.
  final String? size;

  /// Parsed [width], or `null` when absent or non-numeric.
  int? get widthAsInt => int.tryParse(width ?? '');

  /// Parsed [height], or `null` when absent or non-numeric.
  int? get heightAsInt => int.tryParse(height ?? '');

  /// Creates a rendition.
  const GiphyImage({required this.url, this.width, this.height, this.size});

  @override
  List<Object?> get props => [url, width, height, size];
}

/// Paging metadata accompanying a list response.
class GiphyPagination extends Equatable {
  /// Total number of results GIPHY claims to have for this query.
  ///
  /// Treat this as advisory: for trending endpoints GIPHY frequently reports a
  /// value far larger than what it will actually serve.
  final int totalCount;

  /// Number of items in the current page.
  final int count;

  /// Offset of the current page.
  final int offset;

  /// Creates paging metadata.
  const GiphyPagination({
    required this.totalCount,
    required this.count,
    required this.offset,
  });

  /// The highest `offset` GIPHY's search endpoints will accept.
  ///
  /// Requests beyond this are rejected with HTTP 400, so callers must stop
  /// paging here regardless of what [totalCount] claims.
  static const int maxOffset = 4999;

  /// Whether another page is likely available.
  ///
  /// Accounts for both [totalCount] and GIPHY's hard [maxOffset] ceiling.
  bool get hasMore {
    final next = offset + count;
    return next < totalCount && next <= maxOffset;
  }

  @override
  List<Object?> get props => [totalCount, count, offset];
}
