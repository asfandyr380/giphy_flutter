# giphy_flutter

A production-ready Flutter SDK and UI package for integrating GIPHY search and selection into your Flutter apps.

## Features

- **Clean Architecture**: Built with separation of concerns.
- **Dio-powered Networking**: Robust HTTP client with interceptors.
- **Infinite Scrolling**: Lazy loading of GIFs and Stickers.
- **UI Included**: Ready-to-use `GiphyBottomSheet` for GIF selection.
- **Highly Configurable**: Supports content ratings, limits, and more.
- **Optimized Performance**: Debounced searching and request cancellation.

## Getting Started

### 1. Add dependency

Add this to your `pubspec.yaml`:

```yaml
dependencies:
  giphy_flutter:
    path: ./path/to/giphy_flutter
```

### 2. Get GIPHY API Key

Create an app on the [GIPHY Developers Portal](https://developers.giphy.com/) to get your API key.

## Usage

### Open GIPHY Selection Bottom Sheet

```dart
final gif = await GiphyBottomSheet.open(
  context,
  apiKey: 'YOUR_GIPHY_API_KEY',
  rating: 'g', // Optional: g, pg, pg-13, r
  type: GiphyType.gif, // Optional: gif, sticker
);

if (gif != null) {
  print('Selected GIF: ${gif.images.original.url}');
}
```

### Manual API Usage

```dart
final repository = GiphyRepositoryImpl(apiKey: 'YOUR_GIPHY_API_KEY');

// Search GIFs
final response = await repository.searchGifs(query: 'funny cats');
final gifs = response.data;

// Trending GIFs
final trending = await repository.trendingGifs();
```

## Architecture

This package follows Clean Architecture:
- **Core**: Networking (Dio), Interceptors.
- **Domain**: Entities and Repository interfaces.
- **Data**: Models (DTOs) and Repository implementations.
- **Presentation**: UI widgets and Pagination controllers.

## Compliance

This package complies with GIPHY's developer guidelines by:
- Displaying "Powered by GIPHY" in the UI.
- Respecting content ratings.
- Using recommended endpoints.

## Testing

Run tests using:

```bash
flutter test
```

## License

MIT
