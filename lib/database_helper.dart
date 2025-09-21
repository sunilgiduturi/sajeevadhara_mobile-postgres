import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'song_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  
  // Replace with your GCP instance external IP
  static const String API_BASE_URL = 'https://sajeevadhara.duckdns.org/api';
  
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
          // Simplified PRAGMA settings for compatibility
          try {
            await db.execute('PRAGMA foreign_keys = ON');
          } catch (e) {
            debugPrint('Foreign keys pragma failed (not critical): $e');
          }
        },
      );

      debugPrint('Database initialized successfully');
      return db;
    } catch (e) {
      debugPrint('Database initialization error: $e');
      throw Exception('Failed to initialize database: $e');
    }
  }

  Future<void> _createDB(Database db, int version) async {
    debugPrint('Creating database schema version $version');
    
    await db.transaction((txn) async {
      await txn.execute('''
        CREATE TABLE songs (
          song_number INTEGER PRIMARY KEY,
          title TEXT NOT NULL,
          pallavi TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE charanam (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          song_number INTEGER NOT NULL,
          verse_text TEXT NOT NULL,
          FOREIGN KEY (song_number) REFERENCES songs(song_number) ON DELETE CASCADE
        )
      ''');

      // Indexes for performance
      await txn.execute('CREATE INDEX idx_songs_title ON songs(title)');
      await txn.execute('CREATE INDEX idx_charanam_song ON charanam(song_number)');
    });
    
    debugPrint('Database schema created successfully');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    debugPrint('Upgrading database from version $oldVersion to $newVersion');
    // Add migration logic here if needed in the future
  }

  Future<List<Song>> getAllSongs() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> songMaps = await db.query('songs', orderBy: 'song_number ASC');
      
      List<Song> songs = [];
      for (var songMap in songMaps) {
        final charanamMaps = await db.query(
          'charanam',
          where: 'song_number = ?',
          whereArgs: [songMap['song_number']],
          orderBy: 'id ASC',
        );
        
        final charanamList = charanamMaps.map((c) => c['verse_text'] as String).toList();
        
        songs.add(Song(
          songNumber: songMap['song_number'] as int,
          title: songMap['title'] as String,
          pallavi: songMap['pallavi'] as String,
          charanam: charanamList,
        ));
      }
      
      debugPrint('Loaded ${songs.length} songs from SQLite');
      return songs;
    } catch (e) {
      debugPrint('Error loading songs from SQLite: $e');
      return [];
    }
  }

  // Enhanced Redis-aware sync method
  Future<void> syncWithPostgresAPI({Function(double)? onProgress}) async {
    final db = await database;
    final lastSyncTime = await _getLastSyncTime();
    debugPrint('🔥 Redis-aware sync starting with last sync: $lastSyncTime');

    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        final songCountBefore = await db.query('songs');
        debugPrint('Songs in SQLite before sync: ${songCountBefore.length}');

        if (onProgress != null) onProgress(0.2);

        // Enhanced request with cache headers
        final uri = Uri.parse('$API_BASE_URL/songs?last_updated=$lastSyncTime');
        final response = await http.get(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'User-Agent': 'Sajeevadhara/2.0.0',
            'X-App-Version': '2.0.0',
            'X-Cache-Aware': 'true',
          },
        ).timeout(const Duration(seconds: 30));

        if (response.statusCode != 200) {
          throw Exception('HTTP ${response.statusCode}: ${response.body}');
        }

        final data = json.decode(response.body);
        
        // Check if response came from Redis cache
        final bool isCached = data['cached'] ?? false;
        final String syncTime = data['sync_time'] ?? DateTime.now().toIso8601String();
        
        if (isCached) {
          debugPrint('🚀 REDIS CACHE HIT! Super fast response received');
        } else {
          debugPrint('💾 Fresh data from PostgreSQL (cache miss)');
        }

        final List songsResponse = data['songs'] ?? [];
        final List charanamResponse = data['charanam'] ?? [];

        debugPrint('📊 Sync stats: ${songsResponse.length} songs, ${charanamResponse.length} verses (cached: $isCached)');

        if (onProgress != null) onProgress(0.5);

        if (songsResponse.isNotEmpty || charanamResponse.isNotEmpty) {
          debugPrint('🔄 Processing ${songsResponse.length + charanamResponse.length} items...');
          
          // Use individual operations instead of batch for better compatibility
          var processedItems = 0;
          final totalItems = songsResponse.length + charanamResponse.length;

          // Process songs
          for (var song in songsResponse) {
            await db.insert('songs', {
              'song_number': song['song_number'],
              'title': song['title'],
              'pallavi': song['pallavi'],
            }, conflictAlgorithm: ConflictAlgorithm.replace);
            
            processedItems++;
            if (onProgress != null && totalItems > 0) {
              onProgress(0.5 + (processedItems / totalItems) * 0.4);
            }
          }

          // Clear existing charanam for updated songs to avoid duplicates
          final updatedSongNumbers = songsResponse.map((s) => s['song_number']).toList();
          if (updatedSongNumbers.isNotEmpty) {
            for (int songNumber in updatedSongNumbers) {
              await db.delete('charanam', where: 'song_number = ?', whereArgs: [songNumber]);
            }
          }

          // Process charanam
          for (var verse in charanamResponse) {
            await db.insert('charanam', {
              'song_number': verse['song_number'],
              'verse_text': verse['verse_text'],
            });
            
            processedItems++;
            if (onProgress != null && totalItems > 0) {
              onProgress(0.5 + (processedItems / totalItems) * 0.4);
            }
          }

          debugPrint('✅ Database operations completed with Redis acceleration!');
        } else {
          debugPrint('ℹ️ No new data to sync (everything up to date)');
        }

        final songCount = await db.query('songs');
        debugPrint('📱 Final songs count: ${songCount.length}');

        // Save sync time (use server's sync time for accuracy)
        await _saveLastSyncTime(syncTime);
        
        if (isCached) {
          debugPrint('🏁 Redis-cached sync completed in milliseconds!');
        } else {
          debugPrint('🏁 Fresh sync completed and cached for next time');
        }

        if (onProgress != null) onProgress(1.0);
        break; // Success, exit retry loop

      } catch (e) {
        debugPrint('❌ Sync attempt $attempt failed: $e');
        if (attempt == 3) {
          debugPrint('🔄 Sync failed after 3 attempts—using local data');
          if (onProgress != null) onProgress(1.0);
        } else {
          await Future.delayed(Duration(seconds: attempt)); // Exponential backoff
        }
      }
    }
  }

  // Enhanced search method
  Future<List<Song>> searchSongs(String query) async {
    try {
      final db = await database;
      debugPrint('🔍 Searching locally for: "$query"');
      
      // Local search for immediate results
      final List<Map<String, dynamic>> songMaps = await db.rawQuery('''
        SELECT DISTINCT s.song_number, s.title, s.pallavi
        FROM songs s
        LEFT JOIN charanam c ON s.song_number = c.song_number
        WHERE s.title LIKE ? OR s.pallavi LIKE ? 
           OR c.verse_text LIKE ? OR s.song_number = ?
        ORDER BY s.song_number ASC
        LIMIT 50
      ''', ['%$query%', '%$query%', '%$query%', int.tryParse(query) ?? -1]);

      List<Song> songs = [];
      for (var songMap in songMaps) {
        final charanamMaps = await db.query(
          'charanam',
          where: 'song_number = ?',
          whereArgs: [songMap['song_number']],
          orderBy: 'id ASC',
        );
        
        final charanamList = charanamMaps.map((c) => c['verse_text'] as String).toList();
        
        songs.add(Song(
          songNumber: songMap['song_number'] as int,
          title: songMap['title'] as String,
          pallavi: songMap['pallavi'] as String,
          charanam: charanamList,
        ));
      }

      debugPrint('📱 Local search found ${songs.length} results for "$query"');
      return songs;
      
    } catch (e) {
      debugPrint('❌ Search failed: $e');
      return [];
    }
  }

  // Get single song
  Future<Song?> getSong(int songNumber) async {
    try {
      final db = await database;
      final songMaps = await db.query(
        'songs',
        where: 'song_number = ?',
        whereArgs: [songNumber],
        limit: 1,
      );

      if (songMaps.isEmpty) return null;

      final songMap = songMaps.first;
      final charanamMaps = await db.query(
        'charanam',
        where: 'song_number = ?',
        whereArgs: [songNumber],
        orderBy: 'id ASC',
      );

      final charanamList = charanamMaps.map((c) => c['verse_text'] as String).toList();

      return Song(
        songNumber: songMap['song_number'] as int,
        title: songMap['title'] as String,
        pallavi: songMap['pallavi'] as String,
        charanam: charanamList,
      );
    } catch (e) {
      debugPrint('Error getting song $songNumber: $e');
      return null;
    }
  }

  Future<String> _getLastSyncTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('last_sync_time') ?? '1970-01-01T00:00:00Z';
    } catch (e) {
      debugPrint('Error getting last sync time: $e');
      return '1970-01-01T00:00:00Z';
    }
  }

  Future<void> _saveLastSyncTime(String time) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_sync_time', time);
      debugPrint('Saved sync time: $time');
    } catch (e) {
      debugPrint('Error saving sync time: $e');
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
      debugPrint('Database connection closed');
    }
  }
}
