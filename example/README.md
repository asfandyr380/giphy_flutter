# giphy_flutter example

A chat thread you can drop a GIF into — the picker in the place it actually gets
used. Each GIF you pick is filed into the conversation as a strip of footage,
captioned with its GIPHY title; tap one to see the decoded `GiphyGif` the
package handed back.

## Run it

```bash
cd example
flutter run
```

The first screen asks for a GIPHY API key. Create one at
[developers.giphy.com](https://developers.giphy.com) — the free tier is plenty.
The key is held in memory for the session only.

To skip that screen, pass the key at build time:

```bash
flutter run --dart-define=GIPHY_API_KEY=your_key
```

## What it demonstrates

The integration is one call in `_ThreadScreenState._pickGif`:

```dart
final gif = await GiphyBottomSheet.open(
  context,
  apiKey: widget.apiKey,
  showTypeSelector: true,
  rating: GiphyRating.pg,
  theme: _pickerTheme,
  labels: _pickerLabels,
);
```

Everything else in `lib/main.dart` is the surrounding app. Along the way it
shows `GiphyTheme.light.copyWith(...)` restyled to a host app's palette,
`GiphyLabels` for replacing the picker's copy, `GiphyRating` for filtering, and
the fields available on a selected `GiphyGif` — id, rating, and the three
renditions with their dimensions and byte sizes.
