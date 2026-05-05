import 'package:flutter/material.dart';

class GiphyTheme {
  final Color backgroundColor;
  final Color searchBarColor;
  final TextStyle searchTextStyle;
  final TextStyle hintStyle;
  final Color handleColor;
  final Color loadingIndicatorColor;

  const GiphyTheme({
    this.backgroundColor = const Color(0xFF121212),
    this.searchBarColor = const Color(0xFF1E1E1E),
    this.searchTextStyle = const TextStyle(color: Colors.white),
    this.hintStyle = const TextStyle(color: Colors.grey),
    this.handleColor = const Color(0xFF424242),
    this.loadingIndicatorColor = Colors.white,
  });

  static const dark = GiphyTheme();
  
  static const light = GiphyTheme(
    backgroundColor: Colors.white,
    searchBarColor: Color(0xFFF5F5F5),
    searchTextStyle: TextStyle(color: Colors.black87),
    hintStyle: TextStyle(color: Colors.grey),
    handleColor: Colors.grey,
    loadingIndicatorColor: Colors.blue,
  );
}
