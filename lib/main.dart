import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/library_providers.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/audio/background_handler.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/playback_queue.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/core/library/db/library_database.dart';
import 'package:mixtape/core/library/db/library_models.dart';
import 'package:mixtape/core/library/db/library_repository.dart';
import 'package:mixtape/core/library/demo_seeder.dart';
import 'package:mixtape/core/library/library_controller.dart';
import 'package:mixtape/core/library/scanner/audio_permission_service.dart';
import 'package:mixtape/core/library/scanner/library_scanner.dart';
import 'package:mixtape/shell/onboarding/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final database = LibraryDatabase();
  final repository = LibraryRepository(database);
  final scanner = LibraryScanner(repository);
  final demoSeeder = DemoSeeder(repository: repository, prefs: prefs);
  const permissionService = AudioPermissionService();

  final engine = AudioEngine();
  await engine.init();
  final audioHandler = await initMixtapeAudioService(engine);

  final libraryController = LibraryController(
    repository: repository,
    scanner: scanner,
    demoSeeder: demoSeeder,
    permissionService: permissionService,
    prefs: prefs,
    audioEngine: engine,
  );
  await libraryController.init();

  runApp(
    ProviderScope(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        audioHandlerProvider.overrideWithValue(audioHandler),
        libraryControllerProvider.overrideWithValue(libraryController),
      ],
      child: const MixtapePhase2App(),
    ),
  );
}

class MixtapePhase2App extends ConsumerWidget {
  const MixtapePhase2App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libraryState =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;

    return MaterialApp(
      title: 'Mixtape — Phase 2 Library & Engine',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E78C7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: libraryState.onboardingCompleted
          ? const Phase2Workspace()
          : const OnboardingScreen(),
    );
  }
}

/// Phase 2 verification workspace: exercises SQLite Library, Scanner,
/// Playlists CRUD, Watched Folders, and the Phase 1 3-Bus DSP Engine.
/// (Y2K / Frutiger Aero Shell UI arrives in Phase 3.)
class Phase2Workspace extends ConsumerStatefulWidget {
  const Phase2Workspace({super.key});

  @override
  ConsumerState<Phase2Workspace> createState() => _Phase2WorkspaceState();
}

class _Phase2WorkspaceState extends ConsumerState<Phase2Workspace>
    with WidgetsBindingObserver {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ref.read(sfxHapticsProvider).init());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref
        .read(audioEngineProvider)
        .setVisualizationActive(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lib =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;

    return Scaffold(
      appBar: AppBar(
        title: Text(switch (_tabIndex) {
          0 => 'Library (${lib.tracks.length})',
          1 => 'Playlists (${lib.playlists.length})',
          2 => 'Folders & Import',
          _ => 'Audio & DSP Engine',
        }),
        actions: [
          if (lib.isScanning)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              tooltip: 'Rescan Local Audio',
              onPressed: () {
                ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
                unawaited(
                  ref.read(libraryControllerProvider).requestPermissionAndScan(),
                );
              },
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: const [
          _LibraryTracksTab(),
          _PlaylistsTab(),
          _FoldersImportTab(),
          _DspEngineTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
          setState(() => _tabIndex = idx);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.library_music_outlined),
            selectedIcon: Icon(Icons.library_music),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.queue_music_outlined),
            selectedIcon: Icon(Icons.queue_music),
            label: 'Playlists',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Folders',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune),
            selectedIcon: Icon(Icons.graphic_eq),
            label: 'Engine',
          ),
        ],
      ),
    );
  }
}

class _LibraryTracksTab extends ConsumerStatefulWidget {
  const _LibraryTracksTab();

  @override
  ConsumerState<_LibraryTracksTab> createState() => _LibraryTracksTabState();
}

class _LibraryTracksTabState extends ConsumerState<_LibraryTracksTab> {
  String _query = '';

  Future<void> _showAddToPlaylistDialog(AudioTrack track) async {
    final controller = ref.read(libraryControllerProvider);
    final playlists = controller.state.playlists;
    if (playlists.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a playlist in the Playlists tab first.'),
        ),
      );
      return;
    }

    final selectedId = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Add "${track.title}" to playlist'),
        children: [
          for (final pl in playlists)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, pl.id),
              child: Text('${pl.name} (${pl.trackCount})'),
            ),
        ],
      ),
    );
    if (selectedId == null) return;
    await controller.addTrackToPlaylist(selectedId, track.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Added track to playlist.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lib =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        const PlaybackSnapshot();
    final controller = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    final filtered = _query.trim().isEmpty
        ? lib.tracks
        : lib.tracks.where((t) {
            final q = _query.toLowerCase();
            return t.title.toLowerCase().contains(q) ||
                t.artist.toLowerCase().contains(q) ||
                t.album.toLowerCase().contains(q);
          }).toList(growable: false);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search local tracks, artists, albums...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        if (lib.scanMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                lib.scanMessage!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('No tracks found in local library.'),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () => unawaited(
                          controller.importFilesManually(),
                        ),
                        icon: const Icon(Icons.file_open),
                        label: const Text('Import Audio Files'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, idx) {
                    final track = filtered[idx];
                    final isCurrent = playback.currentTrack?.id == track.id;
                    return ListTile(
                      selected: isCurrent,
                      leading: _TrackArtworkThumb(track: track),
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${track.artist} · ${track.album}'
                        '${track.format.isNotEmpty ? ' · ${track.format}' : ''}'
                        '${track.isDemo ? ' · DEMO' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) async {
                          tactile.trigger(TactileEvent.click);
                          if (action == 'playlist') {
                            await _showAddToPlaylistDialog(track);
                          } else if (action == 'delete') {
                            await controller.deleteTrack(track.id);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'playlist',
                            child: Text('Add to Playlist'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Remove from Library'),
                          ),
                        ],
                      ),
                      onTap: () {
                        tactile.trigger(TactileEvent.heavySwitch);
                        final masterIndex = lib.tracks.indexOf(track);
                        if (masterIndex >= 0) {
                          unawaited(controller.playFromAllTracks(masterIndex));
                        }
                      },
                    );
                  },
                ),
        ),
        if (playback.currentTrack != null) const _MiniNowPlayingBar(),
      ],
    );
  }
}

class _TrackArtworkThumb extends StatelessWidget {
  const _TrackArtworkThumb({required this.track});

  final AudioTrack track;

  @override
  Widget build(BuildContext context) {
    final uri = track.artworkUri;
    if (uri != null && uri.isScheme('file')) {
      final file = File(uri.toFilePath());
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.file(
            file,
            width: 44,
            height: 44,
            fit: BoxFit.cover,
            cacheWidth: 120,
            errorBuilder: (_, _, _) => const _FallbackArtBox(),
          ),
        );
      }
    }
    return const _FallbackArtBox();
  }
}

class _FallbackArtBox extends StatelessWidget {
  const _FallbackArtBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Icon(Icons.music_note, size: 22),
    );
  }
}

class _PlaylistsTab extends ConsumerWidget {
  const _PlaylistsTab();

  Future<void> _promptCreate(BuildContext context, WidgetRef ref) async {
    final textCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Playlist'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Late Night Tape'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(libraryControllerProvider).createPlaylist(name);
  }

  Future<void> _promptRename(
    BuildContext context,
    WidgetRef ref,
    PlaylistModel pl,
  ) async {
    final textCtrl = TextEditingController(text: pl.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Playlist'),
        content: TextField(controller: textCtrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(libraryControllerProvider).renamePlaylist(pl.id, name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;
    final controller = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    tactile.trigger(TactileEvent.click);
                    unawaited(_promptCreate(context, ref));
                  },
                  icon: const Icon(Icons.playlist_add),
                  label: const Text('Create Playlist'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: lib.playlists.isEmpty
              ? const Center(child: Text('No playlists yet.'))
              : ListView.builder(
                  itemCount: lib.playlists.length,
                  itemBuilder: (context, index) {
                    final pl = lib.playlists[index];
                    return ListTile(
                      leading: const Icon(Icons.queue_music),
                      title: Text(pl.name),
                      subtitle: Text('${pl.trackCount} track(s)'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) async {
                          tactile.trigger(TactileEvent.click);
                          if (action == 'rename') {
                            await _promptRename(context, ref, pl);
                          } else if (action == 'delete') {
                            await controller.deletePlaylist(pl.id);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'rename', child: Text('Rename')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                      onTap: () {
                        tactile.trigger(TactileEvent.click);
                        unawaited(
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  _PlaylistDetailScreen(playlist: pl),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _PlaylistDetailScreen extends ConsumerStatefulWidget {
  const _PlaylistDetailScreen({required this.playlist});

  final PlaylistModel playlist;

  @override
  ConsumerState<_PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<_PlaylistDetailScreen> {
  List<AudioTrack> _tracks = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final rows = await ref
        .read(libraryControllerProvider)
        .getPlaylistTracks(widget.playlist.id);
    if (!mounted) return;
    setState(() {
      _tracks = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.playlist.name),
        actions: [
          if (_tracks.isNotEmpty)
            IconButton(
              tooltip: 'Play Playlist',
              onPressed: () {
                tactile.trigger(TactileEvent.heavySwitch);
                unawaited(controller.playPlaylist(widget.playlist.id));
              },
              icon: const Icon(Icons.play_arrow),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tracks.isEmpty
          ? const Center(
              child: Text(
                'No tracks in this playlist yet.\nUse the Library tab menu to add tracks.',
                textAlign: TextAlign.center,
              ),
            )
          : ReorderableListView.builder(
              itemCount: _tracks.length,
              onReorderItem: (oldIndex, newIndex) async {
                tactile.trigger(TactileEvent.wheelTick);
                await controller.reorderPlaylistTrack(
                  widget.playlist.id,
                  oldIndex,
                  newIndex,
                );
                await _load();
              },
              itemBuilder: (context, index) {
                final track = _tracks[index];
                return ListTile(
                  key: ValueKey(track.id),
                  leading: _TrackArtworkThumb(track: track),
                  title: Text(track.title),
                  subtitle: Text(track.artist),
                  trailing: IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () async {
                      tactile.trigger(TactileEvent.click);
                      await controller.removeTrackFromPlaylist(
                        widget.playlist.id,
                        track.id,
                      );
                      await _load();
                    },
                  ),
                  onTap: () {
                    tactile.trigger(TactileEvent.heavySwitch);
                    unawaited(
                      controller.playPlaylist(
                        widget.playlist.id,
                        startIndex: index,
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

class _FoldersImportTab extends ConsumerWidget {
  const _FoldersImportTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;
    final controller = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Local Import & Scanning',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Permission: ${lib.hasAudioPermission ? 'Granted' : 'Not granted'}',
                ),
                if (lib.scanMessage != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    lib.scanMessage!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: lib.isScanning
                      ? null
                      : () {
                          tactile.trigger(TactileEvent.click);
                          unawaited(controller.requestPermissionAndScan());
                        },
                  icon: const Icon(Icons.search),
                  label: const Text('Scan Device Music & Downloads'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: lib.isScanning
                      ? null
                      : () {
                          tactile.trigger(TactileEvent.click);
                          unawaited(controller.importFilesManually());
                        },
                  icon: const Icon(Icons.audio_file),
                  label: const Text('Import Individual Audio Files'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: lib.isScanning
                      ? null
                      : () {
                          tactile.trigger(TactileEvent.click);
                          unawaited(controller.addWatchedFolderViaPicker());
                        },
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: const Text('Watch Custom Local Folder'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                title: Text('Watched Folders (${lib.watchedFolders.length})'),
                subtitle: const Text(
                  'Default Android Music/ & Downloads/ are scanned automatically.',
                ),
              ),
              for (final folder in lib.watchedFolders)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.folder),
                  title: Text(folder.folderPath),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      tactile.trigger(TactileEvent.click);
                      unawaited(
                        controller.removeWatchedFolder(folder.folderPath),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Factory Demo Tracks (CC0)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        tactile.trigger(TactileEvent.click);
                        unawaited(controller.restoreDemoTracks());
                      },
                      child: const Text('Restore Demo Tracks'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        tactile.trigger(TactileEvent.click);
                        unawaited(controller.removeDemoTracks());
                      },
                      child: const Text('Remove Demo Tracks'),
                    ),
                    TextButton(
                      onPressed: () {
                        tactile.trigger(TactileEvent.click);
                        unawaited(controller.resetOnboardingForTesting());
                      },
                      child: const Text('Replay Onboarding'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniNowPlayingBar extends ConsumerWidget {
  const _MiniNowPlayingBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        const PlaybackSnapshot();
    final handler = ref.read(audioHandlerProvider);
    final tactile = ref.read(sfxHapticsProvider);
    final track = playback.currentTrack;
    if (track == null) return const SizedBox.shrink();

    return Material(
      elevation: 4,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        dense: true,
        leading: _TrackArtworkThumb(track: track),
        title: Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(playback.isPlaying ? Icons.pause : Icons.play_arrow),
              onPressed: () {
                tactile.trigger(TactileEvent.heavySwitch);
                if (playback.isPlaying) {
                  unawaited(handler.pause());
                } else {
                  unawaited(handler.play());
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.skip_next),
              onPressed: () {
                tactile.trigger(TactileEvent.click);
                unawaited(handler.skipToNext());
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DspEngineTab extends ConsumerWidget {
  const _DspEngineTab();

  String _fmt(Duration d) {
    final totalSec = d.inSeconds.clamp(0, 359999);
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        const PlaybackSnapshot();
    final dsp =
        ref.watch(dspStateProvider).asData?.value ??
        const DspState(profile: DspPresets.clean);
    final meter =
        ref.watch(audioMeterProvider).asData?.value ??
        AudioMeterSnapshot.zero();

    final engine = ref.read(audioEngineProvider);
    final handler = ref.read(audioHandlerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    final durationMs = playback.duration.inMilliseconds.toDouble();
    final posMs = playback.position.inMilliseconds
        .toDouble()
        .clamp(0.0, durationMs > 0 ? durationMs : 1.0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 80,
                  child: CustomPaint(
                    painter: _FftPainter(meter.fftBins),
                    size: Size.infinite,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: meter.leftLevel, minHeight: 6),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: meter.rightLevel, minHeight: 6),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  playback.currentTrack?.title ?? 'No track loaded',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  playback.currentTrack?.artist ?? '—',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Slider(
                  value: posMs,
                  max: durationMs > 0 ? durationMs : 1.0,
                  onChanged: durationMs > 0
                      ? (v) => handler.seek(Duration(milliseconds: v.round()))
                      : null,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(playback.position)),
                    Text(_fmt(playback.duration)),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      color: playback.shuffleEnabled
                          ? Theme.of(context).colorScheme.primary
                          : null,
                      onPressed: () {
                        tactile.trigger(TactileEvent.click);
                        engine.setShuffle(!playback.shuffleEnabled);
                      },
                      icon: const Icon(Icons.shuffle),
                    ),
                    IconButton(
                      onPressed: () {
                        tactile.trigger(TactileEvent.click);
                        unawaited(handler.skipToPrevious());
                      },
                      icon: const Icon(Icons.skip_previous, size: 30),
                    ),
                    FilledButton(
                      onPressed: () {
                        tactile.trigger(TactileEvent.heavySwitch);
                        if (playback.isPlaying) {
                          unawaited(handler.pause());
                        } else {
                          unawaited(handler.play());
                        }
                      },
                      child: Icon(
                        playback.isPlaying ? Icons.pause : Icons.play_arrow,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        tactile.trigger(TactileEvent.click);
                        unawaited(handler.skipToNext());
                      },
                      icon: const Icon(Icons.skip_next, size: 30),
                    ),
                    IconButton(
                      color: playback.repeatMode != QueueRepeatMode.off
                          ? Theme.of(context).colorScheme.primary
                          : null,
                      onPressed: () {
                        tactile.trigger(TactileEvent.click);
                        engine.cycleRepeatMode();
                      },
                      icon: Icon(
                        playback.repeatMode == QueueRepeatMode.one
                            ? Icons.repeat_one
                            : Icons.repeat,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Real-Time Medium DSP',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Row(
                      children: [
                        const Text('Bypass'),
                        Switch(
                          value: dsp.bypassEnabled,
                          onChanged: (v) {
                            tactile.trigger(TactileEvent.click);
                            engine.setBypass(v);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in DspPresets.all)
                      ChoiceChip(
                        label: Text(preset.name),
                        selected: dsp.profile.id == preset.id,
                        onSelected: (_) {
                          tactile.trigger(TactileEvent.dialDetent);
                          engine.applyDspProfile(preset);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FftPainter extends CustomPainter {
  _FftPainter(this.bins);

  final List<double> bins;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF0E151D);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      bg,
    );
    if (bins.isEmpty) return;
    final barW = size.width / bins.length;
    final paint = Paint()..color = const Color(0xFF4CC3FF);
    for (var i = 0; i < bins.length; i++) {
      final h = (bins[i] * (size.height - 8)).clamp(2.0, size.height - 8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * barW + 1,
            size.height - h - 4,
            (barW - 2).clamp(1.0, barW),
            h,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FftPainter oldDelegate) => true;
}
