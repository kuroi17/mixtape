import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database hosting the shared music library, playlists, and
/// watched directories.
class LibraryDatabase {
  LibraryDatabase({this.databaseName = 'mixtape_library.db'});

  static const int schemaVersion = 1;

  final String databaseName;
  Database? _db;

  Future<Database> open() async {
    if (_db != null && _db!.isOpen) return _db!;

    final databasesPath = await getDatabasesPath();
    final fullPath = p.join(databasesPath, databaseName);

    _db = await openDatabase(
      fullPath,
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createV1Schema(db);
      },
    );
    return _db!;
  }

  Future<void> _createV1Schema(Database db) async {
    await db.execute('''
      CREATE TABLE tracks (
        id TEXT PRIMARY KEY,
        file_path TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        artist TEXT NOT NULL,
        album TEXT NOT NULL,
        duration_ms INTEGER NOT NULL DEFAULT 0,
        artwork_cache_path TEXT,
        format TEXT NOT NULL DEFAULT '',
        is_asset INTEGER NOT NULL DEFAULT 0,
        is_demo INTEGER NOT NULL DEFAULT 0,
        date_added INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_tracks_title ON tracks(title COLLATE NOCASE)
    ''');

    await db.execute('''
      CREATE TABLE playlists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE playlist_tracks (
        playlist_id TEXT NOT NULL,
        track_id TEXT NOT NULL,
        position INTEGER NOT NULL,
        PRIMARY KEY (playlist_id, track_id),
        FOREIGN KEY (playlist_id) REFERENCES playlists(id) ON DELETE CASCADE,
        FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_playlist_tracks_order
      ON playlist_tracks(playlist_id, position)
    ''');

    await db.execute('''
      CREATE TABLE watched_folders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        folder_path TEXT NOT NULL UNIQUE,
        date_added INTEGER NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }
}
