// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Local Storage Service

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/album_model.dart';
import '../models/artist_model.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';

class StorageService {
  static const String _keyFavorites = 'auramusic_favorites';
  static const String _keyRecents = 'auramusic_recents';
  static const String _keyRecentAlbums = 'auramusic_recent_albums';
  static const String _keyRecentSearches = 'auramusic_recent_searches';
  static const String _keyRecentSearchedSongs = 'auramusic_recent_searched_songs';
  static const String _keyRecentArtists = 'auramusic_recent_artists';
  static const String _keyReelsAlgorithm = 'auramusic_reels_algo_settings';
  static const String _keyPlaylists = 'auramusic_playlists';
  static const String _keyOffline = 'auramusic_offline_vault';
  static const String _keyVolume = 'auramusic_volume';
  static const String _keyShuffle = 'auramusic_shuffle';

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // --- FAVORITES (LIKED SONGS) ---
  static List<Song> getFavorites() {
    if (_prefs == null) return [];
    final jsonList = _prefs!.getStringList(_keyFavorites) ?? [];
    return jsonList.map((str) {
      try {
        final map = jsonDecode(str) as Map<String, dynamic>;
        final s = Song.fromJson(map);
        s.isFavorite = true;
        return s;
      } catch (_) {
        return null;
      }
    }).whereType<Song>().toList();
  }

  static Future<void> saveFavorite(Song song) async {
    if (_prefs == null) await init();
    final favs = getFavorites();
    if (!favs.any((s) => s.id == song.id)) {
      song.isFavorite = true;
      favs.insert(0, song);
      final jsonList = favs.map((s) => jsonEncode(s.toJson())).toList();
      await _prefs!.setStringList(_keyFavorites, jsonList);
    }
  }

  static Future<void> removeFavorite(String songId) async {
    if (_prefs == null) await init();
    final favs = getFavorites();
    favs.removeWhere((s) => s.id == songId);
    final jsonList = favs.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs!.setStringList(_keyFavorites, jsonList);
  }

  static bool isFavorite(String songId) {
    if (_prefs == null) return false;
    final favs = getFavorites();
    return favs.any((s) => s.id == songId);
  }

  static Future<bool> toggleFavorite(Song song) async {
    if (isFavorite(song.id)) {
      await removeFavorite(song.id);
      return false;
    } else {
      await saveFavorite(song);
      return true;
    }
  }

  // --- PLAYLISTS ---
  static List<Playlist> getPlaylists() {
    if (_prefs == null) return [];
    final jsonList = _prefs!.getStringList(_keyPlaylists) ?? [];
    return jsonList.map((str) {
      try {
        return Playlist.fromJson(jsonDecode(str) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<Playlist>().toList();
  }

  static Future<Playlist> createPlaylist(String name, [String description = '']) async {
    if (_prefs == null) await init();
    final list = getPlaylists();
    final newPl = Playlist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: description,
    );
    list.add(newPl);
    await _savePlaylists(list);
    return newPl;
  }

  static Future<void> addSongToPlaylist(String playlistId, Song song) async {
    if (_prefs == null) await init();
    final list = getPlaylists();
    final plIndex = list.indexWhere((p) => p.id == playlistId);
    if (plIndex != -1) {
      final pl = list[plIndex];
      if (!pl.songs.any((s) => s.id == song.id)) {
        pl.songs.add(song);
        await _savePlaylists(list);
      }
    }
  }

  static Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    if (_prefs == null) await init();
    final list = getPlaylists();
    final plIndex = list.indexWhere((p) => p.id == playlistId);
    if (plIndex != -1) {
      list[plIndex].songs.removeWhere((s) => s.id == songId);
      await _savePlaylists(list);
    }
  }

  static Future<void> deletePlaylist(String playlistId) async {
    if (_prefs == null) await init();
    final list = getPlaylists();
    list.removeWhere((p) => p.id == playlistId);
    await _savePlaylists(list);
  }

  static Future<void> _savePlaylists(List<Playlist> list) async {
    final jsonList = list.map((p) => jsonEncode(p.toJson())).toList();
    await _prefs!.setStringList(_keyPlaylists, jsonList);
  }

  // --- OFFLINE VAULT SONGS ---
  static List<Song> getOfflineSongs() {
    if (_prefs == null) return [];
    final jsonList = _prefs!.getStringList(_keyOffline) ?? [];
    return jsonList.map((str) {
      try {
        return Song.fromJson(jsonDecode(str) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<Song>().toList();
  }

  static Future<void> saveOfflineSongs(List<Song> songs) async {
    if (_prefs == null) await init();
    final jsonList = songs.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs!.setStringList(_keyOffline, jsonList);
  }

  // --- RECENTS ---
  static List<Song> getRecents() {
    if (_prefs == null) return [];
    final jsonList = _prefs!.getStringList(_keyRecents) ?? [];
    return jsonList.map((str) {
      try {
        return Song.fromJson(jsonDecode(str));
      } catch (_) {
        return null;
      }
    }).whereType<Song>().toList();
  }

  static Future<void> addRecent(Song song) async {
    if (_prefs == null) await init();
    final recents = getRecents();
    recents.removeWhere((s) => s.id == song.id);
    recents.insert(0, song);
    if (recents.length > 50) recents.removeLast();
    final jsonList = recents.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs!.setStringList(_keyRecents, jsonList);
  }

  // --- RECENT ALBUMS ---
  static List<Album> getRecentAlbums() {
    if (_prefs == null) return [];
    final jsonList = _prefs!.getStringList(_keyRecentAlbums) ?? [];
    return jsonList.map((str) {
      try {
        return Album.fromJson(jsonDecode(str) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<Album>().toList();
  }

  static Future<void> addRecentAlbum(Album album) async {
    if (_prefs == null) await init();
    final recents = getRecentAlbums();
    recents.removeWhere((a) => a.id == album.id);
    recents.insert(0, album);
    if (recents.length > 20) recents.removeLast();
    final jsonList = recents.map((a) => jsonEncode(a.toJson())).toList();
    await _prefs!.setStringList(_keyRecentAlbums, jsonList);
  }

  // --- RECENT SEARCH QUERIES ---
  static List<String> getRecentSearches() {
    if (_prefs == null) return [];
    return _prefs!.getStringList(_keyRecentSearches) ?? [];
  }

  static Future<void> addRecentSearch(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return;
    if (_prefs == null) await init();
    final searches = getRecentSearches();
    searches.removeWhere((s) => s.toLowerCase() == clean.toLowerCase());
    searches.insert(0, clean);
    if (searches.length > 15) searches.removeLast();
    await _prefs!.setStringList(_keyRecentSearches, searches);
  }

  static Future<void> removeRecentSearch(String query) async {
    if (_prefs == null) await init();
    final searches = getRecentSearches();
    searches.removeWhere((s) => s.toLowerCase() == query.trim().toLowerCase());
    await _prefs!.setStringList(_keyRecentSearches, searches);
  }

  static Future<void> clearRecentSearches() async {
    if (_prefs == null) await init();
    await _prefs!.remove(_keyRecentSearches);
  }

  // --- RECENT SEARCHED SONGS ---
  static List<Song> getRecentSearchedSongs() {
    if (_prefs == null) return [];
    final jsonList = _prefs!.getStringList(_keyRecentSearchedSongs) ?? [];
    return jsonList.map((str) {
      try {
        return Song.fromJson(jsonDecode(str) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<Song>().toList();
  }

  static Future<void> addRecentSearchedSong(Song song) async {
    if (_prefs == null) await init();
    final songs = getRecentSearchedSongs();
    songs.removeWhere((s) => s.id == song.id);
    songs.insert(0, song);
    if (songs.length > 20) songs.removeLast();
    final jsonList = songs.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs!.setStringList(_keyRecentSearchedSongs, jsonList);
  }

  static Future<void> removeRecentSearchedSong(String songId) async {
    if (_prefs == null) await init();
    final songs = getRecentSearchedSongs();
    songs.removeWhere((s) => s.id == songId);
    final jsonList = songs.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs!.setStringList(_keyRecentSearchedSongs, jsonList);
  }

  static Future<void> clearRecentSearchedSongs() async {
    if (_prefs == null) await init();
    await _prefs!.remove(_keyRecentSearchedSongs);
  }

  // --- REELS ALGORITHM SETTINGS ---
  static Map<String, dynamic> getReelsAlgoSettings() {
    if (_prefs == null) return {};
    final raw = _prefs!.getString(_keyReelsAlgorithm);
    if (raw == null || raw.isEmpty) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveReelsAlgoSettings(Map<String, dynamic> settings) async {
    if (_prefs == null) await init();
    await _prefs!.setString(_keyReelsAlgorithm, jsonEncode(settings));
  }

  // --- RECENT ARTISTS ---
  static List<Artist> getRecentArtists() {
    if (_prefs == null) return [];
    final jsonList = _prefs!.getStringList(_keyRecentArtists) ?? [];
    return jsonList.map((str) {
      try {
        return Artist.fromJson(jsonDecode(str) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<Artist>().toList();
  }

  static Future<void> addRecentArtist(Artist artist) async {
    if (_prefs == null) await init();
    final recents = getRecentArtists();
    recents.removeWhere((a) => a.id == artist.id || a.name.toLowerCase() == artist.name.toLowerCase());
    recents.insert(0, artist);
    if (recents.length > 20) recents.removeLast();
    final jsonList = recents.map((a) => jsonEncode(a.toJson())).toList();
    await _prefs!.setStringList(_keyRecentArtists, jsonList);
  }

  // --- VOLUME & SETTINGS ---
  static double getVolume() {
    return _prefs?.getDouble(_keyVolume) ?? 1.0;
  }

  static Future<void> setVolume(double volume) async {
    await _prefs?.setDouble(_keyVolume, volume);
  }

  static bool getShuffle() {
    return _prefs?.getBool(_keyShuffle) ?? false;
  }

  static Future<void> setShuffle(bool val) async {
    await _prefs?.setBool(_keyShuffle, val);
  }
}
