/// A GIPHY SDK and picker UI for Flutter.
///
/// Two entry points cover most needs:
///
/// * [GiphyBottomSheet] — a ready-made modal picker.
/// * [GiphyRepositoryImpl] — direct API access when you are building your own
///   UI.
///
/// ```dart
/// import 'package:giphy_flutter/giphy_flutter.dart';
///
/// final gif = await GiphyBottomSheet.open(context, apiKey: 'YOUR_API_KEY');
/// ```
///
/// Every failure is reported as a [GiphyException] subtype, and the hierarchy is
/// sealed so a `switch` over it is exhaustively checked.
library;

// Core
export 'src/core/di/giphy_service_locator.dart';
export 'src/core/error/giphy_exceptions.dart';
export 'src/core/network/giphy_interceptor.dart';

// Domain
export 'src/domain/entities/giphy_entities.dart';
export 'src/domain/repositories/giphy_repository.dart';
export 'src/domain/usecases/giphy_usecases.dart';

// Data
export 'src/data/datasources/giphy_remote_data_source.dart';
export 'src/data/models/giphy_models.dart';
export 'src/data/repositories/giphy_repository_impl.dart';

// Presentation
export 'src/presentation/controllers/giphy_pagination_controller.dart';
export 'src/presentation/widgets/giphy_bottom_sheet.dart';
export 'src/presentation/widgets/giphy_theme.dart';
