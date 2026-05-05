import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';

abstract class GiphyRepository {
  Future<GiphyResponseContainer<List<GiphyGif>>> searchGifs({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
  });

  Future<GiphyResponseContainer<List<GiphyGif>>> trendingGifs({
    int limit = 25,
    int offset = 0,
    String? rating,
  });

  Future<GiphyResponseContainer<GiphyGif>> randomGif({
    String? tag,
    String? rating,
  });

  Future<GiphyResponseContainer<List<GiphyGif>>> searchStickers({
    required String query,
    int limit = 25,
    int offset = 0,
    String? rating,
  });
}

class GiphyResponseContainer<T> {
  final T data;
  final GiphyPagination? pagination;

  GiphyResponseContainer({
    required this.data,
    this.pagination,
  });
}
