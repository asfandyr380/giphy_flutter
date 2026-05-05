import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/src/data/datasources/giphy_remote_data_source.dart';
import 'package:giphy_flutter/src/data/repositories/giphy_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class MockGiphyRemoteDataSource extends Mock implements GiphyRemoteDataSource {}

void main() {
  late GiphyRepositoryImpl repository;
  late MockGiphyRemoteDataSource mockDataSource;

  setUp(() {
    mockDataSource = MockGiphyRemoteDataSource();
    repository = GiphyRepositoryImpl(remoteDataSource: mockDataSource);
  });

  group('GiphyRepository', () {
    test('initialization', () {
      expect(repository, isNotNull);
    });
  });
}
