import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:giphy_flutter/src/data/repositories/giphy_repository_impl.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/presentation/controllers/giphy_pagination_controller.dart';
import 'package:provider/provider.dart';

class GiphyBottomSheet extends HookWidget {
  final String apiKey;
  final String? rating;
  final GiphyType type;
  final bool debug;

  const GiphyBottomSheet({
    super.key,
    required this.apiKey,
    this.rating,
    this.type = GiphyType.gif,
    this.debug = false,
  });

  static Future<GiphyGif?> open(
    BuildContext context, {
    required String apiKey,
    String? rating,
    GiphyType type = GiphyType.gif,
    bool debug = false,
  }) {
    return showModalBottomSheet<GiphyGif>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GiphyBottomSheet(
        apiKey: apiKey,
        rating: rating,
        type: type,
        debug: debug,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = useMemoized(
      () => GiphyRepositoryImpl(apiKey: apiKey, debug: debug),
    );

    return ChangeNotifierProvider(
      create: (_) => GiphyPaginationController(
        repository: repository,
        type: type,
        rating: rating,
      )..loadTrending(),
      child: _GiphyBottomSheetContent(),
    );
  }
}

class _GiphyBottomSheetContent extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GiphyPaginationController>();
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
      decoration: const BoxDecoration(
        color: Color(0xFF121212),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          _buildHandle(),
          _buildSearchBar(context, searchController, debouncer, controller),
          Expanded(child: _buildGrid(controller, scrollController)),
        ],
      ),
    );
  }

  Widget _buildHandle() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.grey[600],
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
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: searchController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search GIPHY',
          hintStyle: TextStyle(color: Colors.grey[400]),
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          filled: true,
          fillColor: Colors.grey[900],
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

  Widget _buildGrid(
    GiphyPaginationController controller,
    ScrollController scrollController,
  ) {
    if (controller.isLoading && controller.gifs.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (controller.gifs.isEmpty && !controller.isLoading) {
      return const Center(
        child: Text('No results found', style: TextStyle(color: Colors.white)),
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
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        final gif = controller.gifs[index];
        return GestureDetector(
          onTap: () => Navigator.of(context).pop(gif),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: gif.images.fixedHeight.url,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(color: Colors.grey[900]),
              errorWidget: (context, url, error) => const Icon(Icons.error),
            ),
          ),
        );
      },
    );
  }
}
