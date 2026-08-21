import 'package:flutter/material.dart';

/// Colours and text styles used by [GiphyBottomSheet] and its subwidgets.
///
/// Two ready-made themes are provided — [GiphyTheme.dark] and
/// [GiphyTheme.light] — or derive your own with [copyWith]:
///
/// ```dart
/// GiphyBottomSheet.open(
///   context,
///   apiKey: apiKey,
///   theme: GiphyTheme.light.copyWith(loadingIndicatorColor: Colors.purple),
/// );
/// ```
@immutable
class GiphyTheme {
  /// Background of the sheet.
  final Color backgroundColor;

  /// Fill colour of the search field and of image placeholders.
  final Color searchBarColor;

  /// Text style for typed search text and body copy.
  final TextStyle searchTextStyle;

  /// Text style for the search field's placeholder.
  final TextStyle hintStyle;

  /// Colour of the drag handle and of the selected type chip.
  final Color handleColor;

  /// Colour of progress indicators.
  final Color loadingIndicatorColor;

  /// Text style for the "Powered by GIPHY" attribution.
  ///
  /// Must stay legible against [backgroundColor] — this is why the attribution
  /// is themed rather than hardcoded.
  final TextStyle attributionStyle;

  /// Colour of the error icon shown when a request fails.
  final Color errorColor;

  /// Creates a theme. Defaults describe the dark appearance.
  const GiphyTheme({
    this.backgroundColor = const Color(0xFF121212),
    this.searchBarColor = const Color(0xFF1E1E1E),
    this.searchTextStyle = const TextStyle(color: Colors.white),
    this.hintStyle = const TextStyle(color: Colors.grey),
    this.handleColor = const Color(0xFF424242),
    this.loadingIndicatorColor = Colors.white,
    this.attributionStyle = const TextStyle(
      color: Colors.white54,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    ),
    this.errorColor = const Color(0xFFEF5350),
  });

  /// Dark appearance, suitable for dark-mode apps.
  static const GiphyTheme dark = GiphyTheme();

  /// Light appearance.
  static const GiphyTheme light = GiphyTheme(
    backgroundColor: Colors.white,
    searchBarColor: Color(0xFFF5F5F5),
    searchTextStyle: TextStyle(color: Colors.black87),
    hintStyle: TextStyle(color: Colors.grey),
    handleColor: Colors.grey,
    loadingIndicatorColor: Colors.blue,
    attributionStyle: TextStyle(
      color: Colors.black54,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    ),
    errorColor: Color(0xFFD32F2F),
  );

  /// Returns a copy of this theme with the given fields replaced.
  GiphyTheme copyWith({
    Color? backgroundColor,
    Color? searchBarColor,
    TextStyle? searchTextStyle,
    TextStyle? hintStyle,
    Color? handleColor,
    Color? loadingIndicatorColor,
    TextStyle? attributionStyle,
    Color? errorColor,
  }) {
    return GiphyTheme(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      searchBarColor: searchBarColor ?? this.searchBarColor,
      searchTextStyle: searchTextStyle ?? this.searchTextStyle,
      hintStyle: hintStyle ?? this.hintStyle,
      handleColor: handleColor ?? this.handleColor,
      loadingIndicatorColor:
          loadingIndicatorColor ?? this.loadingIndicatorColor,
      attributionStyle: attributionStyle ?? this.attributionStyle,
      errorColor: errorColor ?? this.errorColor,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GiphyTheme &&
        other.backgroundColor == backgroundColor &&
        other.searchBarColor == searchBarColor &&
        other.searchTextStyle == searchTextStyle &&
        other.hintStyle == hintStyle &&
        other.handleColor == handleColor &&
        other.loadingIndicatorColor == loadingIndicatorColor &&
        other.attributionStyle == attributionStyle &&
        other.errorColor == errorColor;
  }

  @override
  int get hashCode => Object.hash(
        backgroundColor,
        searchBarColor,
        searchTextStyle,
        hintStyle,
        handleColor,
        loadingIndicatorColor,
        attributionStyle,
        errorColor,
      );
}
