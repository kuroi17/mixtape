import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/core/library/db/library_models.dart';
import 'package:mixtape/core/library/library_controller.dart';

/// Singleton [LibraryController] overridden at app bootstrap in `main()`.
final libraryControllerProvider = Provider<LibraryController>((ref) {
  throw UnimplementedError(
    'libraryControllerProvider must be overridden in main()',
  );
});

/// Live shared library stream (tracks, playlists, watched folders, scan status).
final libraryStateProvider = StreamProvider<LibraryState>((ref) async* {
  final controller = ref.watch(libraryControllerProvider);
  yield controller.state;
  yield* controller.stream;
});
