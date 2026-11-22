import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/core/settings/app_settings.dart';

/// Singleton [AppSettingsController] overridden at app bootstrap in `main()`.
final appSettingsControllerProvider = Provider<AppSettingsController>((ref) {
  throw UnimplementedError(
    'appSettingsControllerProvider must be overridden in main()',
  );
});

/// Live global app settings stream.
final appSettingsProvider = StreamProvider<AppSettings>((ref) async* {
  final controller = ref.watch(appSettingsControllerProvider);
  yield controller.state;
  yield* controller.stream;
});
