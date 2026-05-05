import 'package:giphy_flutter/src/data/datasources/giphy_remote_data_source.dart';
import 'package:giphy_flutter/src/data/repositories/giphy_repository_impl.dart';
import 'package:giphy_flutter/src/domain/usecases/giphy_usecases.dart';

class GiphyServiceLocator {
  static final GiphyServiceLocator _instance = GiphyServiceLocator._internal();
  factory GiphyServiceLocator() => _instance;
  GiphyServiceLocator._internal();

  final Map<String, GiphyDependencies> _cache = {};

  GiphyDependencies getDependencies(String apiKey) {
    return _cache.putIfAbsent(apiKey, () => GiphyDependencies._(apiKey));
  }
}

class GiphyDependencies {
  final GiphyRemoteDataSource remoteDataSource;
  final GiphyRepositoryImpl repository;
  final SearchGifsUseCase searchGifsUseCase;
  final GetTrendingGifsUseCase getTrendingGifsUseCase;
  final GetTrendingStickersUseCase getTrendingStickersUseCase;
  final SearchStickersUseCase searchStickersUseCase;

  factory GiphyDependencies._(String apiKey) {
    final dataSource = GiphyRemoteDataSourceImpl(apiKey: apiKey);
    final repository = GiphyRepositoryImpl(remoteDataSource: dataSource);
    
    return GiphyDependencies._internal(
      remoteDataSource: dataSource,
      repository: repository,
      searchGifsUseCase: SearchGifsUseCase(repository),
      getTrendingGifsUseCase: GetTrendingGifsUseCase(repository),
      getTrendingStickersUseCase: GetTrendingStickersUseCase(repository),
      searchStickersUseCase: SearchStickersUseCase(repository),
    );
  }

  GiphyDependencies._internal({
    required this.remoteDataSource,
    required this.repository,
    required this.searchGifsUseCase,
    required this.getTrendingGifsUseCase,
    required this.getTrendingStickersUseCase,
    required this.searchStickersUseCase,
  });
}
