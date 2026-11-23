import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/library/db/library_database.dart';
import 'package:mixtape/core/library/db/library_models.dart';
import 'package:sqflite/sqflite.dart';

/// SQLite-backed repository for tracks, playlists, and watched local folders.
class LibraryRepository {
  LibraryRepository(this._database);

  final LibraryDatabase _database;

  Future<Database> get _db => _database.open();

  // ---------------------------------------------------------------------------
  // Track Serialization Helpers (Pure & Testable)
  // ---------------------------------------------------------------------------

  static Map<String, Object?> trackToRow(
    AudioTrack track, {
    int? dateAddedMs,
  }) {
    final artPath = track.artworkUri != null && track.artworkUri!.isScheme('file')
        ? track.artworkUri!.toFilePath()
        : null;
    return <String, Object?>{
      'id': track.id,
      'file_path': track.sourcePath,
      'title': track.title,
      'artist': track.artist,
      'album': track.album,
      'duration_ms': track.duration.inMilliseconds,
      'artwork_cache_path': artPath,
      'format': track.format,
      'is_asset': track.isAsset ? 1 : 0,
      'is_demo': track.isDemo ? 1 : 0,
      'date_added': dateAddedMs ?? DateTime.now().millisecondsSinceEpoch,
    };
  }

  static AudioTrack trackFromRow(Map<String, Object?> row) {
    final artPath = row['artwork_cache_path'] as String?;
    return AudioTrack(
      id: row['id'] as String,
      sourcePath: row['file_path'] as String,
      title: row['title'] as String,
      artist: row['artist'] as String,
      album: row['album'] as String,
      duration: Duration(milliseconds: (row['duration_ms'] as int?) ?? 0),
      artworkUri: artPath != null && artPath.isNotEmpty
          ? Uri.file(artPath)
          : null,
      format: (row['format'] as String?) ?? '',
      isAsset: ((row['is_asset'] as int?) ?? 0) == 1,
      isDemo: ((row['is_demo'] as int?) ?? 0) == 1,
    );
  }

  // ---------------------------------------------------------------------------
  // Tracks CRUD
  // ---------------------------------------------------------------------------

  Future<List<AudioTrack>> getAllTracks() async {
    final db = await _db;
    final rows = await db.query(
      'tracks',
      orderBy: 'is_demo ASC, title COLLATE NOCASE ASC',
    );
    return rows.map(trackFromRow).toList(growable: false);
  }

  Future<Set<String>> getIndexedLocalFilePaths() async {
    final db = await _db;
    final rows = await db.query(
      'tracks',
      columns: ['file_path'],
      where: 'is_asset = 0',
    );
    return rows.map((r) => r['file_path'] as String).toSet();
  }

  Future<void> upsertTracks(List<AudioTrack> tracks) async {
    if (tracks.isEmpty) return;
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    for (final track in tracks) {
      final row = trackToRow(track, dateAddedMs: now);
      batch.rawInsert('''
        INSERT INTO tracks (id, file_path, title, artist, album, duration_ms, artwork_cache_path, format, is_asset, is_demo, date_added)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(file_path) DO UPDATE SET
          title = excluded.title,
          artist = excluded.artist,
          album = excluded.album,
          duration_ms = excluded.duration_ms,
          artwork_cache_path = COALESCE(excluded.artwork_cache_path, tracks.artwork_cache_path),
          format = excluded.format
      ''', [
        row['id'],
        row['file_path'],
        row['title'],
        row['artist'],
        row['album'],
        row['duration_ms'],
        row['artwork_cache_path'],
        row['format'],
        row['is_asset'],
        row['is_demo'],
        row['date_added'],
      ]);
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteTrack(String trackId) async {
    final db = await _db;
    await db.delete('tracks', where: 'id = ?', whereArgs: [trackId]);
  }

  Future<int> deleteDemoTracks() async {
    final db = await _db;
    return db.delete('tracks', where: 'is_demo = 1');
  }

  Future<int> removeMissingLocalTracks(Set<String> missingPaths) async {
    if (missingPaths.isEmpty) return 0;
    final db = await _db;
    var removed = 0;
    final batch = db.batch();
    for (final path in missingPaths) {
      batch.delete(
        'tracks',
        where: 'file_path = ? AND is_asset = 0',
        whereArgs: [path],
      );
      removed++;
    }
    await batch.commit(noResult: true);
    return removed;
  }

  // ---------------------------------------------------------------------------
  // Playlists CRUD
  // ---------------------------------------------------------------------------

  Future<List<PlaylistModel>> getAllPlaylists() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT p.id, p.name, p.created_at, p.updated_at,
             COUNT(pt.track_id) AS track_count
      FROM playlists p
      LEFT JOIN playlist_tracks pt ON pt.playlist_id = p.id
      GROUP BY p.id
      ORDER BY p.updated_at DESC, p.name COLLATE NOCASE ASC
    ''');
    return rows
        .map(
          (row) => PlaylistModel(
            id: row['id'] as String,
            name: row['name'] as String,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              row['created_at'] as int,
            ),
            updatedAt: DateTime.fromMillisecondsSinceEpoch(
              row['updated_at'] as int,
            ),
            trackCount: (row['track_count'] as int?) ?? 0,
          ),
        )
        .toList(growable: false);
  }

  Future<PlaylistModel> createPlaylist(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Playlist name cannot be empty.');
    }
    final db = await _db;
    final now = DateTime.now();
    final ms = now.millisecondsSinceEpoch;
    final id = 'pl_${ms}_${trimmed.hashCode.abs()}';

    await db.insert('playlists', <String, Object?>{
      'id': id,
      'name': trimmed,
      'created_at': ms,
      'updated_at': ms,
    });

    return PlaylistModel(
      id: id,
      name: trimmed,
      createdAt: now,
      updatedAt: now,
      trackCount: 0,
    );
  }

  Future<void> renamePlaylist(String playlistId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final db = await _db;
    await db.update(
      'playlists',
      <String, Object?>{
        'name': trimmed,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [playlistId],
    );
  }

  Future<void> deletePlaylist(String playlistId) async {
    final db = await _db;
    await db.delete('playlists', where: 'id = ?', whereArgs: [playlistId]);
  }

  Future<List<AudioTrack>> getPlaylistTracks(String playlistId) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT t.*
      FROM tracks t
      INNER JOIN playlist_tracks pt ON pt.track_id = t.id
      WHERE pt.playlist_id = ?
      ORDER BY pt.position ASC
    ''',
      [playlistId],
    );
    return rows.map(trackFromRow).toList(growable: false);
  }

  Future<void> addTrackToPlaylist(String playlistId, String trackId) async {
    final db = await _db;
    await db.transaction((txn) async {
      final res = await txn.rawQuery(
        'SELECT COALESCE(MAX(position), -1) AS max_pos '
        'FROM playlist_tracks WHERE playlist_id = ?',
        [playlistId],
      );
      final nextPos = ((res.first['max_pos'] as int?) ?? -1) + 1;
      await txn.insert('playlist_tracks', <String, Object?>{
        'playlist_id': playlistId,
        'track_id': trackId,
        'position': nextPos,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await txn.update(
        'playlists',
        <String, Object?>{'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    });
  }

  Future<void> removeTrackFromPlaylist(
    String playlistId,
    String trackId,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'playlist_tracks',
        where: 'playlist_id = ? AND track_id = ?',
        whereArgs: [playlistId, trackId],
      );
      await _reindexPlaylistPositions(txn, playlistId);
      await txn.update(
        'playlists',
        <String, Object?>{'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    });
  }

  Future<void> reorderPlaylistTrack(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'playlist_tracks',
        columns: ['track_id'],
        where: 'playlist_id = ?',
        whereArgs: [playlistId],
        orderBy: 'position ASC',
      );
      if (rows.isEmpty) return;
      final trackIds = rows.map((r) => r['track_id'] as String).toList();
      if (oldIndex < 0 || oldIndex >= trackIds.length) return;
      final target = newIndex.clamp(0, trackIds.length - 1);

      final moved = trackIds.removeAt(oldIndex);
      trackIds.insert(target, moved);

      for (var i = 0; i < trackIds.length; i++) {
        await txn.update(
          'playlist_tracks',
          <String, Object?>{'position': i},
          where: 'playlist_id = ? AND track_id = ?',
          whereArgs: [playlistId, trackIds[i]],
        );
      }
      await txn.update(
        'playlists',
        <String, Object?>{'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    });
  }

  Future<void> _reindexPlaylistPositions(
    DatabaseExecutor txn,
    String playlistId,
  ) async {
    final rows = await txn.query(
      'playlist_tracks',
      columns: ['track_id'],
      where: 'playlist_id = ?',
      whereArgs: [playlistId],
      orderBy: 'position ASC',
    );
    for (var i = 0; i < rows.length; i++) {
      await txn.update(
        'playlist_tracks',
        <String, Object?>{'position': i},
        where: 'playlist_id = ? AND track_id = ?',
        whereArgs: [playlistId, rows[i]['track_id']],
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Watched Folders CRUD
  // ---------------------------------------------------------------------------

  Future<List<WatchedFolder>> getWatchedFolders() async {
    final db = await _db;
    final rows = await db.query('watched_folders', orderBy: 'date_added ASC');
    return rows
        .map(
          (row) => WatchedFolder(
            id: row['id'] as int,
            folderPath: row['folder_path'] as String,
            dateAdded: DateTime.fromMillisecondsSinceEpoch(
              row['date_added'] as int,
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<void> addWatchedFolder(String folderPath) async {
    final cleaned = folderPath.trim();
    if (cleaned.isEmpty) return;
    final db = await _db;
    await db.insert('watched_folders', <String, Object?>{
      'folder_path': cleaned,
      'date_added': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeWatchedFolder(String folderPath) async {
    final db = await _db;
    await db.delete(
      'watched_folders',
      where: 'folder_path = ?',
      whereArgs: [folderPath],
    );
  }
}
