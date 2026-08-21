import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giphy_flutter/src/core/di/giphy_service_locator.dart';
import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:giphy_flutter/src/presentation/controllers/giphy_pagination_controller.dart';
import 'package:giphy_flutter/src/presentation/widgets/giphy_theme.dart';

/// Text shown in the sheet, so callers can localise it.
///
/// Pass a translated instance to [GiphyBottomSheet.open]:
///
/// ```dart
/// GiphyBottomSheet.open(
///   context,
///   apiKey: apiKey,
///   labels: const GiphyLabels(searchHint: 'GIPHY durchsuchen'),
/// );
/// ```
@immutable
class GiphyLabels {
  /// Placeholder in the search field.
  final String searchHint;

  /// Shown when a query returns nothing.
  final String noResults;

  /// Label of the button that re-runs a failed request.
  final String retry;

  /// Label of the chip selecting GIFs.
  final String gifs;

  /// Label of the chip selecting stickers.
  final String stickers;

  /// GIPHY attribution text.
  ///
  /// GIPHY's marks guidelines require visible attribution; changing this to
  /// something that does not credit GIPHY may breach their API terms.
  final String attribution;

  /// Accessibility label for a grid tile whose GIF has no title.
  final String untitledGif;

  /// Creates a label set. Defaults are in English.
  const GiphyLabels({
    this.searchHint = 'Search GIPHY',
    this.noResults = 'No results found',
    this.retry = 'Retry',
    this.gifs = 'GIFs',
    this.stickers = 'Stickers',
    this.attribution = 'Powered by GIPHY',
    this.untitledGif = 'Untitled GIF',
  });
}

/// A modal sheet that lets the user search GIPHY and pick a GIF or sticker.
///
/// Open it with [GiphyBottomSheet.open], which resolves to the chosen
/// [GiphyGif] or to `null` if the sheet was dismissed:
///
/// ```dart
/// final gif = await GiphyBottomSheet.open(context, apiKey: 'YOUR_API_KEY');
/// if (gif != null) {
///   debugPrint(gif.images.original.url);
/// }
/// ```
///
/// The sheet owns its networking: it acquires a shared HTTP client for [apiKey]
/// on mount and releases it on dispose.
class GiphyBottomSheet extends StatefulWidget {
  /// GIPHY API key used for every request.
  final String apiKey;

  /// Content-rating filter. Leave `null` to accept everything GIPHY returns.
  final GiphyRating? rating;

  /// Content type shown when the sheet opens.
  final GiphyType initialType;

  /// Colours and text styles.
  final GiphyTheme theme;

  /// Whether to show the GIFs/Stickers selector.
  final bool showTypeSelector;

  /// Results requested per page, clamped to GIPHY's maximum of 50.
  final int pageSize;

  /// How long to wait after typing stops before searching.
  final Duration searchDebounce;

  /// Sheet height as a fraction of the screen height.
  final double heightFactor;

  /// Localisable strings.
  final GiphyLabels labels;

  /// Creates the sheet contents.
  ///
  /// Most callers want [GiphyBottomSheet.open] instead, which presents this
  /// inside a modal route.
  const GiphyBottomSheet({
    super.key,
    required this.apiKey,
    this.rating,
    this.initialType = GiphyType.gif,
    this.theme = GiphyTheme.dark,
    this.showTypeSelector = false,
    this.pageSize = 25,
    this.searchDebounce = const Duration(milliseconds: 300),
    this.heightFactor = 0.8,
    this.labels = const GiphyLabels(),
  });

  /// Presents the picker as a modal bottom sheet.
  ///
  /// Completes with the selected [GiphyGif], or `null` when dismissed.
  static Future<GiphyGif?> open(
    BuildContext context, {
    required String apiKey,
    GiphyRating? rating,
    GiphyType initialType = GiphyType.gif,
    GiphyTheme theme = GiphyTheme.dark,
    bool showTypeSelector = false,
    int pageSize = 25,
    Duration searchDebounce = const Duration(milliseconds: 300),
    double heightFactor = 0.8,
    GiphyLabels labels = const GiphyLabels(),
    bool useSafeArea = true,
  }) {
    return showModalBottomSheet<GiphyGif>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: useSafeArea,
      builder: (_) => GiphyBottomSheet(
        apiKey: apiKey,
        rating: rating,
        initialType: initialType,
        theme: theme,
        showTypeSelector: showTypeSelector,
        pageSize: pageSize,
        searchDebounce: searchDebounce,
        heightFactor: heightFactor,
        labels: labels,
      ),
    );
  }

  @override
  State<GiphyBottomSheet> createState() => _GiphyBottomSheetState();
}

class _GiphyBottomSheetState extends State<GiphyBottomSheet> {
  /// Distance from the bottom of the grid at which the next page is requested.
  static const double _loadMoreThreshold = 200;

  late GiphyPaginationController _controller;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  /// API key whose locator entry this state currently holds.
  String? _acquiredKey;

  @override
  void initState() {
    super.initState();
    _controller = _createController();
    _scrollController.addListener(_onScroll);
    unawaited(_controller.loadTrending());
  }

  @override
  void didUpdateWidget(GiphyBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The controller is bound to the key, rating and page size; rebuild it when
    // any of those change so results match the current configuration.
    if (oldWidget.apiKey != widget.apiKey ||
        oldWidget.rating != widget.rating ||
        oldWidget.pageSize != widget.pageSize) {
      _controller.dispose();
      _controller = _createController();
      unawaited(_controller.loadTrending());
    }
  }

  GiphyPaginationController _createController() {
    _releaseDependencies();
    final deps = GiphyServiceLocator.instance.acquire(widget.apiKey);
    _acquiredKey = widget.apiKey;

    return GiphyPaginationController.fromUseCases(
      searchGifsUseCase: deps.searchGifsUseCase,
      getTrendingGifsUseCase: deps.getTrendingGifsUseCase,
      getTrendingStickersUseCase: deps.getTrendingStickersUseCase,
      searchStickersUseCase: deps.searchStickersUseCase,
      type: widget.initialType,
      rating: widget.rating,
      pageSize: widget.pageSize,
    );
  }

  void _releaseDependencies() {
    final key = _acquiredKey;
    if (key == null) return;
    _acquiredKey = null;
    GiphyServiceLocator.instance.release(key);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - _loadMoreThreshold) {
      unawaited(_controller.loadMore());
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(widget.searchDebounce, () {
      if (!mounted) return;
      unawaited(_controller.search(value));
    });
  }

  void _onGifSelected(GiphyGif gif) {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(gif);
  }

  @override
  void dispose() {
    // Cancel the debounce first: a pending timer would otherwise fire a request
    // against a controller that is about to be torn down.
    _debounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _controller.dispose();
    _releaseDependencies();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    return Container(
      height: MediaQuery.of(context).size.height * widget.heightFactor,
      decoration: BoxDecoration(
        color: theme.backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          _Handle(theme: theme),
          _SearchField(
            controller: _searchController,
            theme: theme,
            labels: widget.labels,
            onChanged: _onSearchChanged,
          ),
          if (widget.showTypeSelector)
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => _TypeSelector(
                selected: _controller.type,
                theme: theme,
                labels: widget.labels,
                onChanged: _controller.setType,
              ),
            ),
          Expanded(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => _Body(
                controller: _controller,
                scrollController: _scrollController,
                theme: theme,
                labels: widget.labels,
                onSelected: _onGifSelected,
              ),
            ),
          ),
          _Attribution(theme: theme, labels: widget.labels),
        ],
      ),
    );
  }
}

/// The drag affordance at the top of the sheet.
class _Handle extends StatelessWidget {
  const _Handle({required this.theme});

  final GiphyTheme theme;

  @override
  Widget build(BuildContext context) {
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
}

/// Debounced search input.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.theme,
    required this.labels,
    required this.onChanged,
  });

  final TextEditingController controller;
  final GiphyTheme theme;
  final GiphyLabels labels;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: controller,
        style: theme.searchTextStyle,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: labels.searchHint,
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
        onChanged: onChanged,
      ),
    );
  }
}

/// GIFs / Stickers switch.
class _TypeSelector extends StatelessWidget {
  const _TypeSelector({
    required this.selected,
    required this.theme,
    required this.labels,
    required this.onChanged,
  });

  final GiphyType selected;
  final GiphyTheme theme;
  final GiphyLabels labels;
  final ValueChanged<GiphyType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _chip(labels.gifs, GiphyType.gif),
          const SizedBox(width: 8),
          _chip(labels.stickers, GiphyType.sticker),
        ],
      ),
    );
  }

  Widget _chip(String label, GiphyType type) {
    final isSelected = selected == type;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        onTap: () {
          if (isSelected) return;
          HapticFeedback.selectionClick();
          onChanged(type);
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
              color: isSelected
                  ? theme.searchTextStyle.color
                  : theme.hintStyle.color,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

/// Result grid, plus the loading, empty and error states.
class _Body extends StatelessWidget {
  const _Body({
    required this.controller,
    required this.scrollController,
    required this.theme,
    required this.labels,
    required this.onSelected,
  });

  final GiphyPaginationController controller;
  final ScrollController scrollController;
  final GiphyTheme theme;
  final GiphyLabels labels;
  final ValueChanged<GiphyGif> onSelected;

  @override
  Widget build(BuildContext context) {
    // Only take over the whole viewport for an error if there is nothing to
    // show; otherwise keep the loaded results visible and report the failure
    // beneath them.
    final error = controller.error;
    if (error != null && controller.gifs.isEmpty) {
      return _ErrorView(
        message: error.message,
        theme: theme,
        labels: labels,
        onRetry: controller.retry,
      );
    }

    if (controller.isLoading && controller.gifs.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: theme.loadingIndicatorColor),
      );
    }

    if (controller.gifs.isEmpty) {
      return Center(
        child: Text(labels.noResults, style: theme.searchTextStyle),
      );
    }

    final gifs = controller.gifs;
    // Reserve one trailing slot while another page is genuinely on its way.
    final showTrailingLoader = controller.isLoading || error != null;

    return GridView.builder(
      controller: scrollController,
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: gifs.length + (showTrailingLoader ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= gifs.length) {
          return error != null
              ? Center(
                  child: IconButton(
                    icon: Icon(Icons.refresh, color: theme.errorColor),
                    tooltip: labels.retry,
                    onPressed: controller.retry,
                  ),
                )
              : Center(
                  child: CircularProgressIndicator(
                    color: theme.loadingIndicatorColor,
                  ),
                );
        }

        return _GifTile(
          gif: gifs[index],
          theme: theme,
          labels: labels,
          onTap: onSelected,
        );
      },
    );
  }
}

/// A single selectable GIF.
class _GifTile extends StatelessWidget {
  const _GifTile({
    required this.gif,
    required this.theme,
    required this.labels,
    required this.onTap,
  });

  /// Width the thumbnail is decoded at, capping memory use for large GIFs.
  static const int _decodeWidth = 300;

  final GiphyGif gif;
  final GiphyTheme theme;
  final GiphyLabels labels;
  final ValueChanged<GiphyGif> onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      image: true,
      label: gif.title.isEmpty ? labels.untitledGif : gif.title,
      child: GestureDetector(
        onTap: () => onTap(gif),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: CachedNetworkImage(
            imageUrl: gif.images.fixedHeight.url,
            fit: BoxFit.cover,
            memCacheWidth: _decodeWidth,
            maxWidthDiskCache: _decodeWidth,
            placeholder: (context, url) =>
                Container(color: theme.searchBarColor),
            errorWidget: (context, url, error) =>
                Icon(Icons.broken_image, color: theme.errorColor),
          ),
        ),
      ),
    );
  }
}

/// Full-viewport failure state with a retry affordance.
class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.theme,
    required this.labels,
    required this.onRetry,
  });

  final String message;
  final GiphyTheme theme;
  final GiphyLabels labels;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: theme.errorColor, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              style: theme.searchTextStyle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: Text(labels.retry),
            ),
          ],
        ),
      ),
    );
  }
}

/// GIPHY attribution, required by GIPHY's API terms.
class _Attribution extends StatelessWidget {
  const _Attribution({required this.theme, required this.labels});

  final GiphyTheme theme;
  final GiphyLabels labels;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(labels.attribution, style: theme.attributionStyle),
    );
  }
}
