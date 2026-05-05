import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:giphy_flutter/src/core/error/giphy_exceptions.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';
import 'package:giphy_flutter/src/domain/usecases/giphy_usecases.dart';

enum GiphyType { gif, sticker }

class GiphyPaginationController extends ChangeNotifier {
  final SearchGifsUseCase? searchGifsUseCase;
  final GetTrendingGifsUseCase? getTrendingGifsUseCase;
  final GetTrendingStickersUseCase? getTrendingStickersUseCase;
  final SearchStickersUseCase? searchStickersUseCase;
  final GiphyRating? rating;

  GiphyType _type;
  GiphyType get type => _type;

  List<GiphyGif> _gifs = [];
  List<GiphyGif> get gifs => _gifs;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _hasMore = true;
  bool get hasMore => _hasMore;

  GiphyException? _error;
  GiphyException? get error => _error;

  String? _query;
  int _offset = 0;
  final int _limit = 25;
  CancelToken? _cancelToken;
  bool _isDisposed = false;

  GiphyPaginationController({
    this.searchGifsUseCase,
    this.getTrendingGifsUseCase,
    this.getTrendingStickersUseCase,
    this.searchStickersUseCase,
    GiphyType type = GiphyType.gif,
    this.rating,
  }) : _type = type;

  void setType(GiphyType type) {
    if (_type == type) return;
    _type = type;
    reset();
    if (_query != null && _query!.isNotEmpty) {
      search(_query!);
    } else {
      loadTrending();
    }
  }

  Future<void> search(String query) async {
    _query = query;
    _gifs = [];
    _offset = 0;
    _hasMore = true;
    _error = null;
    _safeNotifyListeners();
    await loadMore();
  }

  Future<void> loadTrending() async {
    _query = null;
    _gifs = [];
    _offset = 0;
    _hasMore = true;
    _error = null;
    _safeNotifyListeners();
    await loadMore();
  }

  Future<void> loadMore() async {
    if (_isLoading || !_hasMore) return;

    _isLoading = true;
    _error = null;
    _safeNotifyListeners();

    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    try {
      final GiphyResponseContainer<List<GiphyGif>> response;

      if (_query != null && _query!.isNotEmpty) {
        if (_type == GiphyType.gif) {
          if (searchGifsUseCase == null) throw GiphyUnknownException('SearchGifsUseCase not provided');
          response = await searchGifsUseCase!(SearchGifsParams(
            query: _query!,
            limit: _limit,
            offset: _offset,
            rating: rating,
            cancelToken: _cancelToken,
          ));
        } else {
          if (searchStickersUseCase == null) throw GiphyUnknownException('SearchStickersUseCase not provided');
          response = await searchStickersUseCase!(SearchStickersParams(
            query: _query!,
            limit: _limit,
            offset: _offset,
            rating: rating,
            cancelToken: _cancelToken,
          ));
        }
      } else {
        if (_type == GiphyType.gif) {
          if (getTrendingGifsUseCase == null) throw GiphyUnknownException('GetTrendingGifsUseCase not provided');
          response = await getTrendingGifsUseCase!(GetTrendingGifsParams(
            limit: _limit,
            offset: _offset,
            rating: rating,
            cancelToken: _cancelToken,
          ));
        } else {
          if (getTrendingStickersUseCase == null) throw GiphyUnknownException('GetTrendingStickersUseCase not provided');
          response = await getTrendingStickersUseCase!(GetTrendingGifsParams(
            limit: _limit,
            offset: _offset,
            rating: rating,
            cancelToken: _cancelToken,
          ));
        }
      }

      _gifs.addAll(response.data);
      _offset += response.data.length;
      _hasMore = response.pagination?.hasMore ?? false;
    } on GiphyException catch (e) {
      if (e is! GiphyUnknownException || e.message != 'Request cancelled') {
        _error = e;
      }
    } catch (e) {
      _error = GiphyUnknownException(e.toString());
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  void reset() {
    _cancelToken?.cancel();
    _gifs = [];
    _offset = 0;
    _hasMore = true;
    _error = null;
    _safeNotifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cancelToken?.cancel();
    super.dispose();
  }
}
