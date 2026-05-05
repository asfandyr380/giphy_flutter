import 'package:flutter_test/flutter_test.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/repositories/giphy_repository.dart';
import 'package:giphy_flutter/src/domain/usecases/giphy_usecases.dart';
import 'package:giphy_flutter/src/presentation/controllers/giphy_pagination_controller.dart';
import 'package:mocktail/mocktail.dart';

class MockSearchGifsUseCase extends Mock implements SearchGifsUseCase {}
class MockGetTrendingGifsUseCase extends Mock implements GetTrendingGifsUseCase {}
class MockGetTrendingStickersUseCase extends Mock implements GetTrendingStickersUseCase {}
class MockSearchStickersUseCase extends Mock implements SearchStickersUseCase {}

void main() {
  late GiphyPaginationController controller;
  late MockSearchGifsUseCase mockSearchGifsUseCase;
  late MockGetTrendingGifsUseCase mockGetTrendingGifsUseCase;
  late MockGetTrendingStickersUseCase mockGetTrendingStickersUseCase;
  late MockSearchStickersUseCase mockSearchStickersUseCase;

  setUpAll(() {
    registerFallbackValue(SearchGifsParams(query: ''));
    registerFallbackValue(GetTrendingGifsParams());
    registerFallbackValue(SearchStickersParams(query: ''));
  });

  setUp(() {
    mockSearchGifsUseCase = MockSearchGifsUseCase();
    mockGetTrendingGifsUseCase = MockGetTrendingGifsUseCase();
    mockGetTrendingStickersUseCase = MockGetTrendingStickersUseCase();
    mockSearchStickersUseCase = MockSearchStickersUseCase();
    
    controller = GiphyPaginationController(
      searchGifsUseCase: mockSearchGifsUseCase,
      getTrendingGifsUseCase: mockGetTrendingGifsUseCase,
      getTrendingStickersUseCase: mockGetTrendingStickersUseCase,
      searchStickersUseCase: mockSearchStickersUseCase,
    );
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

    when(() => mockSearchGifsUseCase(any())).thenAnswer((_) async => mockResponse);

    await controller.search('cats');

    expect(controller.isLoading, isFalse);
    verify(() => mockSearchGifsUseCase(any())).called(1);
  });
}
