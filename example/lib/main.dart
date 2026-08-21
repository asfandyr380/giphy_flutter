import 'package:flutter/material.dart';
import 'package:giphy_flutter/giphy_flutter.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GIPHY Flutter Example',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  /// Pass your key at build time:
  /// `flutter run --dart-define=GIPHY_API_KEY=your_key`
  static const String _apiKey = String.fromEnvironment('GIPHY_API_KEY');

  GiphyGif? _selectedGif;

  Future<void> _selectGif() async {
    if (_apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Run with --dart-define=GIPHY_API_KEY=your_key',
          ),
        ),
      );
      return;
    }

    final gif = await GiphyBottomSheet.open(
      context,
      apiKey: _apiKey,
      showTypeSelector: true,
    );

    if (gif != null) {
      setState(() {
        _selectedGif = gif;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GIPHY Flutter'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (_selectedGif != null) ...[
              const Text('Selected GIF:'),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _selectedGif!.images.original.url,
                  height: 200,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 8),
              Text(_selectedGif!.title),
              const SizedBox(height: 32),
            ] else
              const Text('No GIF selected'),
            ElevatedButton.icon(
              onPressed: () => _selectGif(),
              icon: const Icon(Icons.gif),
              label: const Text('Select a GIF'),
            ),
          ],
        ),
      ),
    );
  }
}
