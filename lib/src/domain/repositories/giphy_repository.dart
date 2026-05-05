import 'package:dio/dio.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';

abstract class GiphyRepository {
  Future<GiphyResponseContainer<List<GiphyGif>>> searchGifs({
    required String query,
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  Future<GiphyResponseContainer<List<GiphyGif>>> trendingGifs({
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  Future<GiphyResponseContainer<GiphyGif>> randomGif({
    String? tag,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  Future<GiphyResponseContainer<List<GiphyGif>>> searchStickers({
    required String query,
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
  });

  Future<GiphyResponseContainer<List<GiphyGif>>> trendingStickers({
    int limit = 25,
    int offset = 0,
    GiphyRating? rating,
    CancelToken? cancelToken,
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
