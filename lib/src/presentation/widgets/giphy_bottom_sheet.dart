import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:giphy_flutter/src/data/datasources/giphy_remote_data_source.dart';
import 'package:giphy_flutter/src/data/repositories/giphy_repository_impl.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/domain/usecases/giphy_usecases.dart';
import 'package:giphy_flutter/src/presentation/controllers/giphy_pagination_controller.dart';
import 'package:giphy_flutter/src/presentation/widgets/giphy_theme.dart';
import 'package:provider/provider.dart';

class GiphyBottomSheet extends HookWidget {
  final String apiKey;
  final GiphyRating? rating;
  final GiphyType initialType;
  final GiphyTheme theme;
  final bool showTypeSelector;

  const GiphyBottomSheet({
    super.key,
    required this.apiKey,
    this.rating,
    this.initialType = GiphyType.gif,
    this.theme = GiphyTheme.dark,
    this.showTypeSelector = false,
  });

  static Future<GiphyGif?> open(
    BuildContext context, {
    required String apiKey,
    GiphyRating? rating,
    GiphyType initialType = GiphyType.gif,
    GiphyTheme theme = GiphyTheme.dark,
    bool showTypeSelector = false,
  }) {
    return showModalBottomSheet<GiphyGif>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GiphyBottomSheet(
        apiKey: apiKey,
        rating: rating,
        initialType: initialType,
        theme: theme,
        showTypeSelector: showTypeSelector,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchGifsUseCase = useMemoized(() {
      if (!showTypeSelector && initialType != GiphyType.gif) return null;
      final dataSource = GiphyRemoteDataSourceImpl(apiKey: apiKey);
      final repository = GiphyRepositoryImpl(remoteDataSource: dataSource);
      return SearchGifsUseCase(repository);
    }, [apiKey, showTypeSelector, initialType]);

    final getTrendingGifsUseCase = useMemoized(() {
      if (!showTypeSelector && initialType != GiphyType.gif) return null;
      final dataSource = GiphyRemoteDataSourceImpl(apiKey: apiKey);
      final repository = GiphyRepositoryImpl(remoteDataSource: dataSource);
      return GetTrendingGifsUseCase(repository);
    }, [apiKey, showTypeSelector, initialType]);

    final getTrendingStickersUseCase = useMemoized(() {
      if (!showTypeSelector && initialType != GiphyType.sticker) return null;
      final dataSource = GiphyRemoteDataSourceImpl(apiKey: apiKey);
      final repository = GiphyRepositoryImpl(remoteDataSource: dataSource);
      return GetTrendingStickersUseCase(repository);
    }, [apiKey, showTypeSelector, initialType]);

    final searchStickersUseCase = useMemoized(() {
      if (!showTypeSelector && initialType != GiphyType.sticker) return null;
      final dataSource = GiphyRemoteDataSourceImpl(apiKey: apiKey);
      final repository = GiphyRepositoryImpl(remoteDataSource: dataSource);
      return SearchStickersUseCase(repository);
    }, [apiKey, showTypeSelector, initialType]);

    return Provider.value(
      value: theme,
      child: ChangeNotifierProvider(
        create: (_) => GiphyPaginationController(
          searchGifsUseCase: searchGifsUseCase,
          getTrendingGifsUseCase: getTrendingGifsUseCase,
          getTrendingStickersUseCase: getTrendingStickersUseCase,
          searchStickersUseCase: searchStickersUseCase,
          type: initialType,
          rating: rating,
        )..loadTrending(),
        child: _GiphyBottomSheetContent(showTypeSelector: showTypeSelector),
      ),
    );
  }
}

class _GiphyBottomSheetContent extends HookWidget {
  final bool showTypeSelector;

  const _GiphyBottomSheetContent({required this.showTypeSelector});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GiphyPaginationController>();
    final theme = context.watch<GiphyTheme>();
    final scrollController = useScrollController();
    final searchController = useTextEditingController();
    final debouncer = useRef<Timer?>(null);

    useEffect(() {
      void listener() {
        if (scrollController.position.pixels >=
            scrollController.position.maxScrollExtent - 200) {
          controller.loadMore();
        }
      }

      scrollController.addListener(listener);
      return () => scrollController.removeListener(listener);
    }, [scrollController]);

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: theme.backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          _buildHandle(theme),
          _buildSearchBar(
            context,
            searchController,
            debouncer,
            controller,
            theme,
          ),
          if (showTypeSelector) _buildTypeSelector(controller, theme),
          Expanded(child: _buildBody(controller, scrollController, theme)),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildHandle(GiphyTheme theme) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: theme.handleColor,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildSearchBar(
    BuildContext context,
    TextEditingController searchController,
    ObjectRef<Timer?> debouncer,
    GiphyPaginationController controller,
    GiphyTheme theme,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: searchController,
        style: theme.searchTextStyle,
        decoration: InputDecoration(
          hintText: 'Search GIPHY',
          hintStyle: theme.hintStyle,
          prefixIcon: Icon(Icons.search, color: theme.hintStyle.color),
          filled: true,
          fillColor: theme.searchBarColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onChanged: (value) {
          debouncer.value?.cancel();
          debouncer.value = Timer(const Duration(milliseconds: 300), () {
            if (value.isEmpty) {
              controller.loadTrending();
            } else {
              controller.search(value);
            }
          });
        },
      ),
    );
  }

  Widget _buildTypeSelector(
    GiphyPaginationController controller,
    GiphyTheme theme,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _buildTypeChip('GIFs', GiphyType.gif, controller, theme),
          const SizedBox(width: 8),
          _buildTypeChip('Stickers', GiphyType.sticker, controller, theme),
        ],
      ),
    );
  }

  Widget _buildTypeChip(
    String label,
    GiphyType type,
    GiphyPaginationController controller,
    GiphyTheme theme,
  ) {
    final isSelected = controller.type == type;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        controller.setType(type);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? theme.handleColor : theme.searchBarColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : theme.hintStyle.color,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    GiphyPaginationController controller,
    ScrollController scrollController,
    GiphyTheme theme,
  ) {
    if (controller.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              controller.error!.message,
              style: theme.searchTextStyle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => controller.loadMore(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (controller.isLoading && controller.gifs.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: theme.loadingIndicatorColor),
      );
    }

    if (controller.gifs.isEmpty && !controller.isLoading) {
      return Center(
        child: Text('No results found', style: theme.searchTextStyle),
      );
    }

    return GridView.builder(
      controller: scrollController,
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: controller.gifs.length + (controller.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == controller.gifs.length) {
          return Center(
            child: CircularProgressIndicator(
              color: theme.loadingIndicatorColor,
            ),
          );
        }

        final gif = controller.gifs[index];
        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).pop(gif);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: gif.images.fixedHeight.url,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  Container(color: theme.searchBarColor),
              errorWidget: (context, url, error) => const Icon(Icons.error),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Image.network(
        'https://developers.giphy.com/static/img/powered_by_giphy_dark.png',
        height: 24,
        errorBuilder: (context, error, stackTrace) => const Text(
          'Powered by GIPHY',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
