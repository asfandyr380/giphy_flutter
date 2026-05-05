import 'package:equatable/equatable.dart';

enum GiphyRating {
  g('g'),
  pg('pg'),
  pg13('pg-13'),
  r('r');

  final String value;
  const GiphyRating(this.value);

  @override
  String toString() => value;
}

class GiphyGif extends Equatable {
  final String id;
  final String title;
  final String? url;
  final GiphyImages images;
  final String? rating;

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

class GiphyImages extends Equatable {
  final GiphyImage original;
  final GiphyImage fixedHeight;
  final GiphyImage preview;

  const GiphyImages({
    required this.original,
    required this.fixedHeight,
    required this.preview,
  });

  @override
  List<Object?> get props => [original, fixedHeight, preview];
}

class GiphyImage extends Equatable {
  final String url;
  final String? width;
  final String? height;
  final String? size;

  const GiphyImage({
    required this.url,
    this.width,
    this.height,
    this.size,
  });

  @override
  List<Object?> get props => [url, width, height, size];
}

class GiphyPagination extends Equatable {
  final int totalCount;
  final int count;
  final int offset;

  const GiphyPagination({
    required this.totalCount,
    required this.count,
    required this.offset,
  });

  bool get hasMore => offset + count < totalCount;

  @override
  List<Object?> get props => [totalCount, count, offset];
}
