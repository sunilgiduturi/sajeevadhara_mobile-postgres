import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'song_model.dart';
import 'database_helper.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show debugPrint;

class SearchProvider extends ChangeNotifier {
  List<Song> allSongs;
  List<Song> filteredSongs = [];
  List<Song> favoriteSongs = [];
  List<Song> recentSongs = [];
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  Timer? _debounceTimer;
  bool _isSyncing = false;
  List<Song> _oldSongs = [];

  SearchProvider(this.allSongs) {
    filteredSongs = allSongs;
    _oldSongs = List.from(allSongs);
    _loadFavorites();
    _loadRecentSongs();
    _checkConnectivityAndSync();
  }

  void search(String query) {
    if (query.isEmpty) {
      filteredSongs = allSongs;
    } else {
      filteredSongs = allSongs
          .where((song) =>
              song.title.toLowerCase().contains(query.toLowerCase()) ||
              song.pallavi.toLowerCase().contains(query.toLowerCase()) ||
              song.charanam.any((line) => line.toLowerCase().contains(query.toLowerCase())) ||
              song.songNumber.toString().contains(query))
          .toList();
    }
    notifyListeners();
  }

  Future<void> _loadFavorites() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      List<String>? savedFavorites = prefs.getStringList('favorites');
      if (savedFavorites != null) {
        favoriteSongs =
            allSongs.where((song) => savedFavorites.contains(song.songNumber.toString())).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    }
  }

  Future<void> toggleFavorite(Song song) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String> savedFavorites = prefs.getStringList('favorites') ?? [];

    if (savedFavorites.contains(song.songNumber.toString())) {
      savedFavorites.remove(song.songNumber.toString());
    } else {
      savedFavorites.add(song.songNumber.toString());
    }

    await prefs.setStringList('favorites', savedFavorites);
    await _loadFavorites();
  }

  Future<void> _loadRecentSongs() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      List<String>? recentList = prefs.getStringList('recent');
      if (recentList != null) {
        recentSongs =
            allSongs.where((song) => recentList.contains(song.songNumber.toString())).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading recent songs: $e');
    }
  }

  Future<void> addToRecent(Song song) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String> recentList = prefs.getStringList('recent') ?? [];

    if (recentList.contains(song.songNumber.toString())) {
      recentList.remove(song.songNumber.toString());
    }

    recentList.insert(0, song.songNumber.toString());

    if (recentList.length > 10) {
      recentList.removeLast();
    }

    await prefs.setStringList('recent', recentList);
    await _loadRecentSongs();
  }

  Future<void> _checkConnectivityAndSync() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult != ConnectivityResult.none) {
      await _syncIfNotSyncing();
    }

    Connectivity().onConnectivityChanged.listen((result) async {
      if (result != ConnectivityResult.none) {
        if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
        _debounceTimer = Timer(Duration(seconds: 1), () async {
          await _syncIfNotSyncing();
        });
      }
    });
  }

  Future<void> _syncIfNotSyncing() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      _oldSongs = List.from(allSongs);
      await _dbHelper.syncWithSupabase();
      final updatedSongs = await _dbHelper.getAllSongs();
      allSongs.clear();
      allSongs.addAll(updatedSongs);
      filteredSongs = allSongs; // Reset filteredSongs after sync
      await _loadFavorites();
      await _loadRecentSongs();
      notifyListeners();
    } catch (e) {
      debugPrint('Sync failed: $e');
      allSongs.clear();
      allSongs.addAll(_oldSongs);
      notifyListeners();
    } finally {
      _isSyncing = false;
    }
  }
}