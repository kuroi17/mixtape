import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/library_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/audio/playback_queue.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/core/library/db/library_models.dart';

/// Fast, non-intrusive Y2K slide-up Library & Queue sheet accessible from both
/// the Medium Selector Hub and inside any active Medium.
class SharedLibrarySheet extends ConsumerStatefulWidget {
  const SharedLibrarySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SharedLibrarySheet(),
    );
  }

  @override
  ConsumerState<SharedLibrarySheet> createState() => _SharedLibrarySheetState();
}

class _SharedLibrarySheetState extends ConsumerState<SharedLibrarySheet> {
  int _segment = 0; // 0: Songs, 1: Albums, 2: Playlists, 3: Queue
  String _query = '';

  Future<void> _promptDownloadLink(BuildContext context) async {
    final urlCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final artistCtrl = TextEditingController();
    final controller = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Direct Audio & Cloud Downloader'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste a Google Drive, Dropbox, Internet Archive, or direct '
                '.mp3 / .flac / .wav / .ogg / .m4a link to download directly '
                'into your local Mixtape library.',
                style: TextStyle(fontSize: 12, color: AeroColors.inkSecondary),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Audio or Cloud Link URL *',
                  hintText: 'https://drive.google.com/file/d/... or .mp3',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Custom Song Title (optional)',
                  hintText: 'Leave blank to use filename',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: artistCtrl,
                decoration: const InputDecoration(
                  labelText: 'Custom Artist (optional)',
                  hintText: 'Cloud / Direct Import',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          GlossyPillButton(
            compact: true,
            icon: Icons.download,
            label: 'Download Track',
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    tactile.trigger(TactileEvent.heavySwitch);
    final result = await controller.downloadDirectAudioOrCloudUrl(
      rawUrl: urlCtrl.text,
      customTitle: titleCtrl.text,
      customArtist: artistCtrl.text,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(result.message)));
  }

  @override
  Widget build(BuildContext context) {
    final lib =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        ref.read(audioEngineProvider).snapshot;
    final controller = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xF5131211),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          border: Border(top: BorderSide(color: AeroColors.aquaDeep, width: 2)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 3.5,
              decoration: BoxDecoration(
                color: AeroColors.borderOuter,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SIDE A // LIBRARY',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                          color: AeroColors.aquaDeep,
                        ),
                      ),
                      Text(
                        'Local Archive',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AeroColors.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  ChromePillButton(
                    compact: true,
                    icon: Icons.cloud_download,
                    label: 'URL / Cloud',
                    onPressed: lib.isScanning
                        ? null
                        : () {
                            tactile.trigger(TactileEvent.click);
                            unawaited(_promptDownloadLink(context));
                          },
                  ),
                  const SizedBox(width: 6),
                  ChromePillButton(
                    compact: true,
                    icon: Icons.file_open,
                    label: 'Import',
                    onPressed: lib.isScanning
                        ? null
                        : () {
                            tactile.trigger(TactileEvent.click);
                            unawaited(controller.importFilesManually());
                          },
                  ),
                  const SizedBox(width: 6),
                  ChromeIconButton(
                    size: 34,
                    tooltip: 'Rescan Local Folders',
                    icon: Icons.refresh,
                    onPressed: lib.isScanning
                        ? null
                        : () {
                            tactile.trigger(TactileEvent.click);
                            unawaited(controller.requestPermissionAndScan());
                          },
                  ),
                ],
              ),
            ),

            // Segmented tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: InsetWell(
                borderRadius: 999,
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    _SegmentButton(
                      label: 'Songs (${lib.tracks.length})',
                      selected: _segment == 0,
                      onTap: () {
                        tactile.trigger(TactileEvent.wheelTick);
                        setState(() => _segment = 0);
                      },
                    ),
                    _SegmentButton(
                      label: 'Albums',
                      selected: _segment == 1,
                      onTap: () {
                        tactile.trigger(TactileEvent.wheelTick);
                        setState(() => _segment = 1);
                      },
                    ),
                    _SegmentButton(
                      label: 'Playlists',
                      selected: _segment == 2,
                      onTap: () {
                        tactile.trigger(TactileEvent.wheelTick);
                        setState(() => _segment = 2);
                      },
                    ),
                    _SegmentButton(
                      label: 'Queue',
                      selected: _segment == 3,
                      onTap: () {
                        tactile.trigger(TactileEvent.wheelTick);
                        setState(() => _segment = 3);
                      },
                    ),
                  ],
                ),
              ),
            ),

            if (_segment == 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                child: InsetWell(
                  borderRadius: 12,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  child: TextField(
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      icon: Icon(
                        Icons.search,
                        size: 19,
                        color: AeroColors.inkSecondary,
                      ),
                      hintText: 'Filter songs, artists, albums...',
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
              ),

            if (lib.scanMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    lib.scanMessage!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AeroColors.inkSecondary,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 4),
            Expanded(
              child: switch (_segment) {
                0 => _SongsListPane(query: _query),
                1 => const _AlbumsListPane(),
                2 => const _PlaylistsPane(),
                _ => _QueuePane(playbackQueue: playback.queue),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AeroColors.aquaTop, AeroColors.aquaBounce],
                  )
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: selected ? const Color(0xFF1A1006) : AeroColors.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SongsListPane extends ConsumerWidget {
  const _SongsListPane({required this.query});

  final String query;

  Future<void> _addToPlaylist(
    BuildContext context,
    WidgetRef ref,
    AudioTrack track,
  ) async {
    final controller = ref.read(libraryControllerProvider);
    final playlists = controller.state.playlists;
    if (playlists.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a playlist in the Playlists tab first.'),
        ),
      );
      return;
    }

    final chosenId = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Add "${track.title}"'),
        children: [
          for (final pl in playlists)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, pl.id),
              child: Text('${pl.name} (${pl.trackCount})'),
            ),
        ],
      ),
    );
    if (chosenId == null) return;
    await controller.addTrackToPlaylist(chosenId, track.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Added track to playlist.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        ref.read(audioEngineProvider).snapshot;
    final controller = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    final q = query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? lib.tracks
        : lib.tracks
              .where(
                (t) =>
                    t.title.toLowerCase().contains(q) ||
                    t.artist.toLowerCase().contains(q) ||
                    t.album.toLowerCase().contains(q),
              )
              .toList(growable: false);

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No local tracks match.'),
            const SizedBox(height: 10),
            GlossyPillButton(
              compact: true,
              icon: Icons.file_open,
              label: 'Import Audio Files',
              onPressed: () => unawaited(controller.importFilesManually()),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, idx) {
        final track = filtered[idx];
        final isCurrent = playback.currentTrack?.id == track.id;
        return ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          leading: _ArtworkThumb(track: track, isCurrent: isCurrent),
          title: Text(
            track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
              color: isCurrent ? AeroColors.aquaDeep : AeroColors.inkPrimary,
            ),
          ),
          subtitle: Text(
            '${track.artist} · ${track.album}'
            '${track.format.isNotEmpty ? ' · ${track.format}' : ''}'
            '${track.isDemo ? ' · DEMO' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (action) async {
              tactile.trigger(TactileEvent.click);
              if (action == 'playlist') {
                await _addToPlaylist(context, ref, track);
              } else if (action == 'delete') {
                await controller.deleteTrack(track.id);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'playlist', child: Text('Add to Playlist')),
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
              Navigator.of(context).pop();
            }
          },
        );
      },
    );
  }
}

class _AlbumsListPane extends ConsumerWidget {
  const _AlbumsListPane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;
    final engine = ref.read(audioEngineProvider);
    final tactile = ref.read(sfxHapticsProvider);

    final byAlbum = <String, List<AudioTrack>>{};
    for (final track in lib.tracks) {
      byAlbum.putIfAbsent(track.album, () => <AudioTrack>[]).add(track);
    }
    final albums = byAlbum.entries.toList(growable: false)
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));

    if (albums.isEmpty) {
      return const Center(child: Text('No albums indexed yet.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
      itemCount: albums.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, idx) {
        final entry = albums[idx];
        final first = entry.value.first;
        return ListTile(
          dense: true,
          leading: _ArtworkThumb(track: first, isCurrent: false),
          title: Text(
            entry.key,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text('${first.artist} · ${entry.value.length} track(s)'),
          trailing: const Icon(Icons.play_arrow, color: AeroColors.aquaDeep),
          onTap: () {
            tactile.trigger(TactileEvent.heavySwitch);
            unawaited(
              engine.setQueue(entry.value, startIndex: 0, autoPlay: true),
            );
            Navigator.of(context).pop();
          },
        );
      },
    );
  }
}

class _PlaylistsPane extends ConsumerWidget {
  const _PlaylistsPane();

  Future<void> _promptCreate(BuildContext context, WidgetRef ref) async {
    final textCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Playlist'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Night Drive Mixtape'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          GlossyPillButton(
            compact: true,
            label: 'Create',
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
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
          GlossyPillButton(
            compact: true,
            label: 'Save',
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(libraryControllerProvider).renamePlaylist(pl.id, name);
  }

  Future<void> _promptSpotifyMatch(BuildContext context, WidgetRef ref) async {
    final inputCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final controller = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Spotify Playlist Metadata Bridge'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste a public Spotify playlist/track link OR a list of '
                '"Artist - Song Title" lines. Mixtape will match them against '
                'your local tracks and build the playlist automatically.',
                style: TextStyle(fontSize: 12, color: AeroColors.inkSecondary),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Playlist Name (optional)',
                  hintText: 'Auto-detected or custom name',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: inputCtrl,
                autofocus: true,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Spotify Link or Tracklist *',
                  hintText:
                      'https://open.spotify.com/playlist/...\nor:\nMixtape CC0 Demo - Midnight Tape Loop',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          GlossyPillButton(
            compact: true,
            icon: Icons.auto_awesome,
            label: 'Match & Build',
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirmed != true || inputCtrl.text.trim().isEmpty) return;
    tactile.trigger(TactileEvent.heavySwitch);
    final res = await controller.importSpotifyOrTracklistPlaylist(
      input: inputCtrl.text,
      customPlaylistName: nameCtrl.text,
    );
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(res.playlistName),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Matched in local library: ${res.matchedTracks.length} track(s)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              if (res.missingTracks.isNotEmpty) ...[
                Text(
                  'Missing locally (${res.missingTracks.length}):',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                for (final m in res.missingTracks.take(12))
                  Text(
                    '• ${m.displayLabel}',
                    style: const TextStyle(fontSize: 12),
                  ),
              ] else
                const Text(
                  'All tracks matched cleanly!',
                  style: TextStyle(fontSize: 12),
                ),
            ],
          ),
        ),
        actions: [
          GlossyPillButton(
            compact: true,
            label: 'Done',
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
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
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              GlossyPillButton(
                compact: true,
                icon: Icons.playlist_add,
                label: 'New Playlist',
                onPressed: () {
                  tactile.trigger(TactileEvent.click);
                  unawaited(_promptCreate(context, ref));
                },
              ),
              ChromePillButton(
                compact: true,
                icon: Icons.link,
                label: 'Spotify / Tracklist Match',
                onPressed: lib.isScanning
                    ? null
                    : () {
                        tactile.trigger(TactileEvent.click);
                        unawaited(_promptSpotifyMatch(context, ref));
                      },
              ),
            ],
          ),
        ),
        Expanded(
          child: lib.playlists.isEmpty
              ? const Center(child: Text('No playlists yet.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                  itemCount: lib.playlists.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, idx) {
                    final pl = lib.playlists[idx];
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.queue_music,
                        color: AeroColors.aquaDeep,
                      ),
                      title: Text(
                        pl.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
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
                                  _AeroPlaylistDetailScreen(playlist: pl),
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

class _AeroPlaylistDetailScreen extends ConsumerStatefulWidget {
  const _AeroPlaylistDetailScreen({required this.playlist});

  final PlaylistModel playlist;

  @override
  ConsumerState<_AeroPlaylistDetailScreen> createState() =>
      _AeroPlaylistDetailScreenState();
}

class _AeroPlaylistDetailScreenState
    extends ConsumerState<_AeroPlaylistDetailScreen> {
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
      body: AeroMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: AeroSurface(
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      ChromeIconButton(
                        size: 36,
                        icon: Icons.arrow_back,
                        onPressed: () {
                          tactile.trigger(TactileEvent.click);
                          Navigator.of(context).pop();
                        },
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.playlist.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (_tracks.isNotEmpty)
                        GlossyPillButton(
                          compact: true,
                          icon: Icons.play_arrow,
                          label: 'Play',
                          onPressed: () {
                            tactile.trigger(TactileEvent.heavySwitch);
                            unawaited(
                              controller.playPlaylist(widget.playlist.id),
                            );
                            Navigator.of(context).pop();
                          },
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _tracks.isEmpty
                    ? const Center(
                        child: Text(
                          'No tracks yet.\nAdd tracks from the Songs tab.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: AeroSurface(
                          borderRadius: 18,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: ReorderableListView.builder(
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
                            itemBuilder: (context, idx) {
                              final track = _tracks[idx];
                              return ListTile(
                                key: ValueKey('${track.id}_$idx'),
                                dense: true,
                                leading: _ArtworkThumb(
                                  track: track,
                                  isCurrent: false,
                                ),
                                title: Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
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
                                      startIndex: idx,
                                    ),
                                  );
                                  Navigator.of(context).pop();
                                },
                              );
                            },
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueuePane extends ConsumerWidget {
  const _QueuePane({required this.playbackQueue});

  final List<AudioTrack> playbackQueue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        ref.read(audioEngineProvider).snapshot;
    final engine = ref.read(audioEngineProvider);
    final handler = ref.read(audioHandlerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
          child: Row(
            children: [
              ChromePillButton(
                compact: true,
                icon: Icons.shuffle,
                label: playback.shuffleEnabled ? 'Shuffle On' : 'Shuffle',
                selected: playback.shuffleEnabled,
                onPressed: () {
                  tactile.trigger(TactileEvent.click);
                  engine.setShuffle(!playback.shuffleEnabled);
                },
              ),
              const SizedBox(width: 8),
              ChromePillButton(
                compact: true,
                icon: playback.repeatMode == QueueRepeatMode.one
                    ? Icons.repeat_one
                    : Icons.repeat,
                label: 'Repeat: ${playback.repeatMode.name}',
                selected: playback.repeatMode != QueueRepeatMode.off,
                onPressed: () {
                  tactile.trigger(TactileEvent.click);
                  engine.cycleRepeatMode();
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: playbackQueue.isEmpty
              ? const Center(child: Text('Queue is empty.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                  itemCount: playbackQueue.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, idx) {
                    final track = playbackQueue[idx];
                    final isCurrent = idx == playback.currentIndex;
                    return ListTile(
                      dense: true,
                      leading: _ArtworkThumb(
                        track: track,
                        isCurrent: isCurrent,
                      ),
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: isCurrent
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isCurrent
                              ? AeroColors.aquaDeep
                              : AeroColors.inkPrimary,
                        ),
                      ),
                      subtitle: Text(track.artist),
                      onTap: () {
                        tactile.trigger(TactileEvent.heavySwitch);
                        unawaited(handler.skipToQueueItem(idx));
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ArtworkThumb extends StatelessWidget {
  const _ArtworkThumb({required this.track, required this.isCurrent});

  final AudioTrack track;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final uri = track.artworkUri;
    if (uri != null && uri.isScheme('file')) {
      final file = File(uri.toFilePath());
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            file,
            width: 40,
            height: 40,
            fit: BoxFit.cover,
            cacheWidth: 120,
          ),
        );
      }
    }
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isCurrent
              ? const [AeroColors.aquaTop, AeroColors.aquaBounce]
              : const [AeroColors.wellBottom, AeroColors.wellTop],
        ),
        border: Border.all(color: AeroColors.borderOuter),
      ),
      child: Icon(
        isCurrent ? Icons.equalizer : Icons.music_note,
        size: 19,
        color: isCurrent ? const Color(0xFF1A1006) : AeroColors.inkSecondary,
      ),
    );
  }
}
