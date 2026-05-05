import 'dart:async';
import 'package:flutter/material.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';

enum GiphyType { gif, sticker }

class GiphyPaginationController extends ChangeNotifier {
  final GiphyRepository repository;
  final GiphyType type;
  final String? rating;

  List<GiphyGif> _gifs = [];
  List<GiphyGif> get gifs => _gifs;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _hasMore = true;
  bool get hasMore => _hasMore;

  String? _query;
  int _offset = 0;
  final int _limit = 25;

  GiphyPaginationController({
    required this.repository,
    this.type = GiphyType.gif,
    this.rating,
  });

  Future<void> search(String query) async {
    if (_query == query) return;
    _query = query;
    _gifs = [];
    _offset = 0;
    _hasMore = true;
    notifyListeners();
    await loadMore();
  }

  Future<void> loadTrending() async {
    _query = null;
    _gifs = [];
    _offset = 0;
    _hasMore = true;
    notifyListeners();
    await loadMore();
  }

  Future<void> loadMore() async {
    if (_isLoading || !_hasMore) return;

    _isLoading = true;
    notifyListeners();

    try {
      final GiphyResponseContainer<List<GiphyGif>> response;

      if (_query != null && _query!.isNotEmpty) {
        if (type == GiphyType.gif) {
          response = await repository.searchGifs(
            query: _query!,
            limit: _limit,
            offset: _offset,
            rating: rating,
          );
        } else {
          response = await repository.searchStickers(
            query: _query!,
            limit: _limit,
            offset: _offset,
            rating: rating,
          );
        }
      } else {
        response = await repository.trendingGifs(
          limit: _limit,
          offset: _offset,
          rating: rating,
        );
      }

      _gifs.addAll(response.data);
      _offset += response.data.length;
      _hasMore = response.pagination?.hasMore ?? false;
    } catch (e) {
      // Handle error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void reset() {
    _gifs = [];
    _offset = 0;
    _hasMore = true;
    _query = null;
    notifyListeners();
  }
}
