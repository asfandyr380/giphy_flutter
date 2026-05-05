import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';
import 'package:giphy_flutter/src/presentation/controllers/giphy_pagination_controller.dart';
import 'package:mocktail/mocktail.dart';

class MockGiphyRepository extends Mock implements GiphyRepository {}

void main() {
  late GiphyPaginationController controller;
  late MockGiphyRepository mockRepository;

  setUp(() {
    mockRepository = MockGiphyRepository();
    controller = GiphyPaginationController(repository: mockRepository);
  });

  test('initial state is correct', () {
    expect(controller.gifs, isEmpty);
    expect(controller.isLoading, isFalse);
    expect(controller.hasMore, isTrue);
    expect(controller.error, isNull);
  });

  test('search updates query and loads data', () async {
    final mockResponse = GiphyResponseContainer<List<GiphyGif>>(
      data: [],
      pagination: const GiphyPagination(totalCount: 0, count: 0, offset: 0),
    );

    when(() => mockRepository.searchGifs(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          cancelToken: any(named: 'cancelToken'),
        )).thenAnswer((_) async => mockResponse);

    await controller.search('cats');

    expect(controller.isLoading, isFalse);
    verify(() => mockRepository.searchGifs(
          query: 'cats',
          limit: 25,
          offset: 0,
          cancelToken: any(named: 'cancelToken'),
        )).called(1);
  });
}
