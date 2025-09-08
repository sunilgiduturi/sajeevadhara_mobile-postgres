import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'song_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('songs.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    try {
      final dbPath = await getDatabasesPath();
      debugPrint('Database path: $dbPath');
      final path = join(dbPath, filePath);
      final db = await openDatabase(
        path,
        version: 2,
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          await db.execute('PRAGMA encoding = "UTF-8"');
        },
      );
      debugPrint('Database initialized at: $path');
      return db;
    } catch (e) {
      debugPrint('Error initializing database: $e');
      rethrow;
    }
  }

  Future<void> _createDB(Database db, int version) async {
    const songTable = '''
    CREATE TABLE songs (
      song_number INTEGER PRIMARY KEY,
      title TEXT NOT NULL,
      pallavi TEXT NOT NULL
    )
    ''';
    const charanamTable = '''
    CREATE TABLE charanam (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      song_number INTEGER NOT NULL,
      verse_text TEXT NOT NULL,
      FOREIGN KEY (song_number) REFERENCES songs(song_number) ON DELETE CASCADE
    )
    ''';
    await db.execute(songTable);
    await db.execute(charanamTable);
    debugPrint('Database created with tables: songs, charanam');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    debugPrint('Upgrading database from version $oldVersion to $newVersion');
    if (oldVersion < 2 && newVersion >= 2) {
      const charanamTable = '''
      CREATE TABLE charanam (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_number INTEGER NOT NULL,
        verse_text TEXT NOT NULL,
        FOREIGN KEY (song_number) REFERENCES songs(song_number) ON DELETE CASCADE
      )
      ''';
      await db.execute(charanamTable);
      debugPrint('Charanam table added during upgrade');
    }
  }

  Future<void> _insertSongs(Database db, List<Song> songs) async {
    final batch = db.batch();
    for (var song in songs) {
      batch.insert('songs', song.toJsonForSqlite(), conflictAlgorithm: ConflictAlgorithm.replace);
      for (var verse in song.charanam) {
        batch.insert('charanam', {'song_number': song.songNumber, 'verse_text': verse},
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }
    await batch.commit(noResult: true);
    debugPrint('Inserted ${songs.length} songs into SQLite');
  }

  List<Song> _getSongsForVersion(int version) {
    if (version == 1) {
      return [
        Song(
          songNumber: 1,
          title: "స్తోత్రం చెల్లింతుము",
          pallavi: "స్తోత్రం చెల్లింతుము - స్తుతి స్తోత్రం చెల్లింతుము యేసునాధుని మేలులు తలచి",
          charanam: [
            "దివారాత్రములు - కంటిపాపవలె కాచె దయగల హస్తముతో బ్రోచి నడిపించితివి",
            "గాడాంధకారములో - కన్నీటి లోయలలో కృశించిపోనీయక - కృపలతో బలపరచితివి",
          ],
        ),
        Song(
          songNumber: 2,
          title: "ఆరాధన దైవారాధన",
          pallavi: "ఆరాధన దైవారాధన - ప్రభుయేసు క్రీస్తుకే ఆరాధన ఆత్మతో సత్యముతోను",
          charanam: [
            "ఆరాధన స్తుతి ఆరాధన - యెహోవా యీరే ఆరాధన ఆయనే మన పోషకుడు",
            "ఆరాధన దైవారాధన - షాలోమునకే ఈ ఆరాధన సమాధానమునకు కర్త రాజా",
          ],
        ),
        Song(
          songNumber: 3,
          title: "దేవుని వాగ్దానములను",
          pallavi: "దేవుని వాగ్దానములను మేము బలముగా నమ్మెదము ప్రభుయేసుని ప్రార్థించి",
          charanam: [
            "భూమియు ఆకాశము గతియించిన ప్రభుని వాక్కులు గతియింప నేరవు",
            "అడుగుడి మీరు పొందెదరంచు వెదకుడి మీకు దొరకునటనంచు",
          ],
        ),
        Song(
          songNumber: 4,
          title: "ప్రభు యేసు ఆగమనం",
          pallavi: "ప్రభు యేసు ఆగమనం - అది దేవుని ఆధీనం అతి త్వరలో సంభవము",
          charanam: [
            "మ్రోగును కడబూర ధ్వని - మేఘవాహనుడై మన యేసు వేగముగా రానున్నాడు",
            "తరుణులు ఇరువురి కలిసి - తిరుగలి విసరుచునుండగ ఎత్తబడును ఒక నాతి",
          ],
        ),
      ];
    }
    return [];
  }

  Future<List<Song>> getAllSongs() async {
    final db = await database;
    final List<Map<String, dynamic>> songMaps = await db.query('songs');
    debugPrint('Songs from SQLite: $songMaps');
    List<Song> songs = [];
    for (var songMap in songMaps) {
      final charanamMaps =
          await db.query('charanam', where: 'song_number = ?', whereArgs: [songMap['song_number']]);
      final charanamList = charanamMaps.map((m) => m['verse_text'] as String).toList();
      Song song = Song.fromSqlite(songMap, charanamList);
      String hash = _computeHash(song);
      if (_verifyHash(songMap, hash)) songs.add(song);
    }
    debugPrint('Parsed songs: ${songs.length}');
    return songs;
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    debugPrint('Database closed');
  }

  Future<void> syncWithSupabase({Function(double)? onProgress}) async {
    final db = await database;
    final lastSyncTime = await _getLastSyncTime();
    debugPrint('Last sync time: $lastSyncTime');

    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        final songCountBefore = await db.query('songs');
        debugPrint('Songs in SQLite before sync: ${songCountBefore.length}');

        if (onProgress != null) onProgress(0.2); // 20% - Fetching started
        final songsResponse = await Supabase.instance.client
            .from('songs')
            .select()
            .gt('last_updated', songCountBefore.isEmpty ? '1970-01-01T00:00:00Z' : lastSyncTime);
        final charanamResponse = await Supabase.instance.client
            .from('charanam')
            .select()
            .gt('last_updated', songCountBefore.isEmpty ? '1970-01-01T00:00:00Z' : lastSyncTime);

        debugPrint('Songs from Supabase: ${songsResponse.length}');
        debugPrint('Charanam from Supabase: ${charanamResponse.length}');

        if (onProgress != null) onProgress(0.5); // 50% - Data fetched

        if (songsResponse.isNotEmpty || charanamResponse.isNotEmpty) {
          final batch = db.batch();
          final totalItems = songsResponse.length + charanamResponse.length;
          var processedItems = 0;

          for (var song in songsResponse) {
            batch.insert('songs', {
              'song_number': song['song_number'],
              'title': song['title'],
              'pallavi': song['pallavi'],
            }, conflictAlgorithm: ConflictAlgorithm.replace);
            processedItems++;
            if (onProgress != null && totalItems > 0) {
              onProgress(0.5 + (processedItems / totalItems) * 0.4); // 50%-90%
            }
          }
          for (var verse in charanamResponse) {
            batch.insert('charanam', {
              'song_number': verse['song_number'],
              'verse_text': verse['verse_text'],
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
            processedItems++;
            if (onProgress != null && totalItems > 0) {
              onProgress(0.5 + (processedItems / totalItems) * 0.4); // 50%-90%
            }
          }
          await batch.commit(noResult: true);
          debugPrint('Batch commit completed');
        } else {
          debugPrint('No new songs or verses to sync');
        }

        final songCount = await db.query('songs');
        debugPrint('Songs after sync: ${songCount.length}');

        final newSyncTime = DateTime.now().toUtc().toIso8601String();
        await _saveLastSyncTime(newSyncTime);
        debugPrint('Sync completed successfully with new sync time: $newSyncTime');
        if (onProgress != null) onProgress(1.0); // 100% - Done
        break;
      } catch (e) {
        debugPrint('Sync attempt $attempt failed: $e');
        if (attempt == 3) {
          debugPrint('Sync failed after 3 attempts—using local data');
        }
        await Future.delayed(Duration(seconds: 1));
      }
    }
  }

  Future<String> _getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSync = prefs.getString('last_sync_time') ?? '1970-01-01T00:00:00Z';
    debugPrint('Retrieved last sync time: $lastSync');
    return lastSync;
  }

  Future<void> _saveLastSyncTime(String time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_sync_time', time);
    debugPrint('Saved last sync time: $time');
  }

  String _computeHash(Song song) => '${song.songNumber}${song.title}'.hashCode.toString();
  bool _verifyHash(Map<String, dynamic> map, String hash) => true;
}