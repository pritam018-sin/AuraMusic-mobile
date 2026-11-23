// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - JioSaavn & Radio Client Engine (Standalone Zero-Backend Core)

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../models/album_model.dart';
import '../models/artist_model.dart';
import '../models/song_model.dart';
import '../models/station_model.dart';
import 'connectivity_service.dart';
import 'des_decryptor.dart';

class HomeFeedData {
  final Song? hero;
  final List<Artist> topArtists;
  final List<CuratedPlaylistInfo> curatedPlaylists;
  final List<Song> trendingCharts;

  HomeFeedData({
    this.hero,
    required this.topArtists,
    required this.curatedPlaylists,
    required this.trendingCharts,
  });
}

class CuratedPlaylistInfo {
  final String id;
  final String title;
  final String subtitle;
  final String image;
  final String query;

  CuratedPlaylistInfo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.query,
  });
}

class SaavnService {
  static const String _apiBase = 'https://www.jiosaavn.com/api.php';
  static const String _multiLangCookie = 'L=hindi%2Cbhojpuri%2Cpunjabi%2Charyanvi%2Cbengali%2Cenglish%2Ctamil%2Ctelugu%2Cmarathi%2Cgujarati;';

  /// Safe HTTP GET with strict timeout and instant offline bypass
  static Future<http.Response> _safeGet(
    Uri uri, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    if (ConnectivityService.isOffline) {
      throw const SocketException('Device is offline');
    }
    try {
      final res = await http.get(uri, headers: headers).timeout(timeout);
      ConnectivityService.reportSuccess();
      return res;
    } catch (e) {
      if (e is SocketException || e is TimeoutException || e is http.ClientException) {
        ConnectivityService.reportFailure();
      }
      rethrow;
    }
  }

  static String _decodeHtml(String? text) {
    if (text == null) return '';
    return text
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&#039;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  static String _formatImage(String? url) {
    if (url == null || url.isEmpty) {
      return 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=500&auto=format&fit=crop&q=80';
    }
    return url
        .replaceAll('150x150', '500x500')
        .replaceAll('50x50', '500x500')
        .replaceAll('http://', 'https://');
  }

  static Song? _parseSong(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    try {
      final moreInfo = raw['more_info'] as Map<String, dynamic>? ?? {};
      final encryptedUrl = (moreInfo['encrypted_media_url'] ?? raw['encrypted_media_url'])?.toString();
      final streamUrl = DesEcb.getDirectStreamUrl(encryptedUrl);
      if (streamUrl == null || streamUrl.isEmpty) return null;

      final title = _decodeHtml(raw['title']?.toString() ?? raw['song']?.toString() ?? 'Unknown Track');
      final subtitle = _decodeHtml(raw['subtitle']?.toString() ?? '');
      final album = _decodeHtml(raw['album']?.toString() ?? moreInfo['album']?.toString() ?? '');

      final durationSec = int.tryParse((raw['duration'] ?? moreInfo['duration'] ?? '0').toString()) ?? 0;
      final year = int.tryParse((raw['year'] ?? moreInfo['year'] ?? '0').toString());
      final playCount = (raw['play_count'] ?? moreInfo['play_count'])?.toString();

      // Extract artists
      List<String> artists = [];
      final artistMap = moreInfo['artistMap'] as Map<String, dynamic>?;
      if (artistMap != null) {
        final primary = artistMap['primary_artists'] as List<dynamic>?;
        if (primary != null) {
          for (var a in primary) {
            final name = a['name']?.toString();
            if (name != null && name.isNotEmpty) artists.add(_decodeHtml(name));
          }
        }
      }

      if (artists.isEmpty) {
        final rawSingers = (raw['singers'] ?? moreInfo['singers'])?.toString();
        if (rawSingers != null && rawSingers.isNotEmpty) {
          artists = rawSingers.split(',').map((s) => _decodeHtml(s.trim())).where((s) => s.isNotEmpty).toList();
        }
      }

      if (artists.isEmpty && subtitle.isNotEmpty) {
        artists = [subtitle];
      }

      final primaryArtist = artists.isNotEmpty ? artists.first : 'AuraMusic Artist';

      return Song(
        id: raw['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        subtitle: subtitle,
        album: album,
        year: year,
        duration: durationSec,
        image: _formatImage(raw['image']?.toString()),
        language: (raw['language'] ?? moreInfo['language'] ?? 'hindi').toString().toLowerCase(),
        artists: artists,
        primaryArtist: primaryArtist,
        streamUrl: streamUrl,
        hasLyrics: moreInfo['has_lyrics'] == 'true' || moreInfo['has_lyrics'] == true,
        playCount: playCount,
        bitrate: '320kbps',
      );
    } catch (e) {
      return null;
    }
  }

  /// Search tracks with query (Multi-Language and Regional Aware)
  static Future<List<Song>> search(String query, {int page = 1, int limit = 30}) async {
    if (query.trim().isEmpty) return [];
    try {
      final qLower = query.toLowerCase();
      final isBhojpuri = qLower.contains('bhojpuri') ||
          qLower.contains('pawan') ||
          qLower.contains('khesari') ||
          qLower.contains('shilpi') ||
          qLower.contains('silpi') ||
          qLower.contains('kallu') ||
          qLower.contains('arvind akela') ||
          qLower.contains('pramod premi') ||
          qLower.contains('ankush raja') ||
          qLower.contains('ritesh pandey') ||
          qLower.contains('gunjan') ||
          qLower.contains('neelkamal') ||
          qLower.contains('lollipop') ||
          qLower.contains('raja ji') ||
          qLower.contains('chhalakata');

      final activeCookie = isBhojpuri
          ? 'L=bhojpuri%2Chindi;'
          : _multiLangCookie;

      final uri = Uri.parse('$_apiBase?__call=search.getResults&_format=json&_marker=0&api_version=4&ctx=web6dot0&n=$limit&p=$page&q=${Uri.encodeComponent(query.trim())}');
      final res = await _safeGet(uri, headers: {
        'cookie': activeCookie,
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
      });

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>? ?? [];
        List<Song> songs = [];
        for (var item in results) {
          final song = _parseSong(item as Map<String, dynamic>);
          if (song != null) songs.add(song);
        }
        return songs;
      }
    } catch (_) {}
    return [];
  }

  /// Search Albums with query
  static Future<List<Album>> searchAlbums(String query, {int page = 1, int limit = 20}) async {
    if (query.trim().isEmpty) return [];
    try {
      final uri = Uri.parse('$_apiBase?__call=search.getAlbumResults&_format=json&_marker=0&api_version=4&ctx=web6dot0&n=$limit&p=$page&q=${Uri.encodeComponent(query.trim())}');
      final res = await _safeGet(uri, headers: {
        'cookie': _multiLangCookie,
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
      });

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>? ?? [];
        List<Album> albums = [];
        for (var item in results) {
          if (item is Map<String, dynamic>) {
            albums.add(Album.fromJson(item));
          }
        }
        return albums;
      }
    } catch (_) {}
    return [];
  }

  /// Get Album Details and all tracks
  static Future<Album?> getAlbumDetails(String albumId) async {
    if (albumId.trim().isEmpty) return null;
    try {
      final uri = Uri.parse('$_apiBase?__call=content.getAlbumDetails&_format=json&albumid=${albumId.trim()}&_marker=0&api_version=4&ctx=web6dot0');
      final res = await _safeGet(uri, headers: {
        'cookie': _multiLangCookie,
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
      });

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final album = Album.fromJson(data);
        final rawSongs = data['list'] as List<dynamic>? ?? [];
        List<Song> songs = [];
        for (var item in rawSongs) {
          if (item is Map<String, dynamic>) {
            final song = _parseSong(item);
            if (song != null) songs.add(song);
          }
        }
        return album.copyWith(songs: songs);
      }
    } catch (_) {}
    return null;
  }

  /// Curated Top Artists matching official AuraMusic catalog
  static List<Artist> getCuratedTopArtists() {
    return [
      Artist(id: '459320', name: 'Arijit Singh', image: 'https://c.saavncdn.com/artists/Arijit_Singh_002_20230323062147_500x500.jpg', followerCount: 42500000, query: 'Arijit Singh hits'),
      Artist(id: '456863', name: 'Diljit Dosanjh', image: 'https://c.saavncdn.com/artists/Diljit_Dosanjh_004_20221006184540_500x500.jpg', followerCount: 18400000, query: 'Diljit Dosanjh songs'),
      Artist(id: '455130', name: 'Shreya Ghoshal', image: 'https://c.saavncdn.com/artists/Shreya_Ghoshal_003_20230517075932_500x500.jpg', followerCount: 22100000, query: 'Shreya Ghoshal hits'),
      Artist(id: '482276', name: 'Pawan Singh', image: 'https://c.saavncdn.com/artists/Pawan_Singh_003_20230620063215_500x500.jpg', followerCount: 16500000, query: 'Pawan Singh hits'),
      Artist(id: '468245', name: 'Khesari Lal Yadav', image: 'https://c.saavncdn.com/artists/Khesari_Lal_Yadav_002_20220624095815_500x500.jpg', followerCount: 17200000, query: 'Khesari Lal Yadav superhits'),
      Artist(id: '1244304', name: 'AP Dhillon', image: 'https://c.saavncdn.com/artists/AP_Dhillon_003_20230807094242_500x500.jpg', followerCount: 12800000, query: 'AP Dhillon tracks'),
      Artist(id: '455124', name: 'Pritam', image: 'https://c.saavncdn.com/artists/Pritam_003_20230517082326_500x500.jpg', followerCount: 29800000, query: 'Pritam superhits'),
      Artist(id: '455109', name: 'Atif Aslam', image: 'https://c.saavncdn.com/artists/Atif_Aslam_002_20200814064505_500x500.jpg', followerCount: 31000000, query: 'Atif Aslam evergreen'),
      Artist(id: '455795', name: 'Karan Aujla', image: 'https://c.saavncdn.com/artists/Karan_Aujla_004_20230818115714_500x500.jpg', followerCount: 13900000, query: 'Karan Aujla hits'),
      Artist(id: '1028757', name: 'Shilpi Raj', image: 'https://c.saavncdn.com/artists/Shilpi_Raj_002_20220624095844_500x500.jpg', followerCount: 11400000, query: 'Shilpi Raj hits'),
      Artist(id: '455323', name: 'Kishore Kumar', image: 'https://c.saavncdn.com/artists/Kishore_Kumar_002_20200320074218_500x500.jpg', followerCount: 35000000, query: 'Kishore Kumar 90s classic'),
      Artist(id: '455125', name: 'Sonu Nigam', image: 'https://c.saavncdn.com/artists/Sonu_Nigam_002_20221107085731_500x500.jpg', followerCount: 19500000, query: 'Sonu Nigam best hits'),
      Artist(id: '455919', name: 'Anuv Jain', image: 'https://c.saavncdn.com/artists/Anuv_Jain_002_20220624095650_500x500.jpg', followerCount: 8900000, query: 'Anuv Jain indie acoustic'),
      Artist(id: '455132', name: 'Kumar Sanu', image: 'https://c.saavncdn.com/artists/Kumar_Sanu_002_20200814064540_500x500.jpg', followerCount: 21300000, query: 'Kumar Sanu 90s hits'),
    ];
  }

  static final List<String> _artistSeedQueries = [
    'arijit', 'shreya', 'diljit', 'pritam', 'atif aslam', 'karan aujla',
    'kishore kumar', 'sonu nigam', 'kumar sanu', 'alka yagnik',
    'lata mangeshkar', 'mohit chauhan', 'neha kakkar', 'badshah',
    'honey singh', 'seedhe maut', 'divine', 'sidhu moose wala',
    'pawan singh', 'khesari lal', 'shilpi raj', 'anuv jain', 'prateek kuhad',
    'ar rahman', 'anirudh', 'sid sriram', 'darshan raval', 'jubin nautiyal'
  ];

  static List<Artist>? _cachedTopArtists;

  /// Get live top artists from JioSaavn or fallback to curated list, with pagination
  static Future<List<Artist>> getTopArtists({int page = 1, int limit = 20}) async {
    if (page == 1) {
      if (_cachedTopArtists != null && _cachedTopArtists!.isNotEmpty) {
        return _cachedTopArtists!.take(limit).toList();
      }
      try {
        final uri = Uri.parse('$_apiBase?__call=social.getTopArtists&api_version=4&_format=json&_marker=0&ctx=web6dot0');
        final res = await _safeGet(uri);
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final raw = data['top_artists'] as List<dynamic>?;
          if (raw != null && raw.isNotEmpty) {
            List<Artist> list = [];
            for (var item in raw) {
              final name = _decodeHtml(item['name']?.toString() ?? '');
              if (name.isNotEmpty) {
                list.add(Artist(
                  id: item['artistid']?.toString() ?? item['id']?.toString() ?? '',
                  name: name,
                  image: _formatImage(item['image']?.toString()),
                  followerCount: int.tryParse(item['follower_count']?.toString() ?? '0') ?? 0,
                  query: '$name hits',
                ));
              }
            }
            if (list.length >= 8) {
              _cachedTopArtists = list;
              return list.take(limit).toList();
            }
          }
        }
      } catch (_) {}
      final curated = getCuratedTopArtists();
      _cachedTopArtists = curated;
      return curated.take(limit).toList();
    }

    // Page 2+: Slice from cached top_artists first if available
    if (_cachedTopArtists != null) {
      final startIndex = (page - 1) * limit;
      if (startIndex < _cachedTopArtists!.length) {
        final slice = _cachedTopArtists!.skip(startIndex).take(limit).toList();
        if (slice.length >= limit) return slice;
      }
    }

    // Seed-based live artist exploration across music genres
    final seedIndex = (page - 2) % _artistSeedQueries.length;
    final seed = _artistSeedQueries[seedIndex];
    final subPage = ((page - 2) ~/ _artistSeedQueries.length) + 1;
    return searchArtists(seed, page: subPage, limit: limit);
  }

  /// Search artists with pagination
  static Future<List<Artist>> searchArtists(String query, {int page = 1, int limit = 20}) async {
    if (query.trim().isEmpty) return getTopArtists(page: page, limit: limit);
    try {
      final uri = Uri.parse('$_apiBase?__call=search.getArtistResults&_format=json&_marker=0&api_version=4&ctx=web6dot0&q=${Uri.encodeComponent(query.trim())}&p=$page&n=$limit');
      final res = await _safeGet(uri);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final results = data['results'] as List<dynamic>? ?? [];
        List<Artist> list = [];
        for (var item in results) {
          final name = _decodeHtml(item['name']?.toString() ?? '');
          if (name.isNotEmpty && !name.contains(',')) {
            list.add(Artist(
              id: item['id']?.toString() ?? item['artistid']?.toString() ?? '',
              name: name,
              image: _formatImage(item['image']?.toString()),
              role: item['role']?.toString() ?? 'Artist',
              followerCount: int.tryParse(item['follower_count']?.toString() ?? item['ctr']?.toString() ?? '0') ?? 0,
              query: '$name hits',
            ));
          }
        }
        return list;
      }
    } catch (_) {}
    if (page == 1) {
      return getCuratedTopArtists().where((a) => a.name.toLowerCase().contains(query.toLowerCase())).toList();
    }
    return [];
  }

  /// Curated Playlists matching AuraMusic frontend
  static List<CuratedPlaylistInfo> getCuratedPlaylists() {
    return [
      CuratedPlaylistInfo(
        id: '1134543272',
        title: 'India Superhits Top 50',
        subtitle: 'The 50 most played tracks in India this week',
        image: 'https://c.saavncdn.com/editorial/Hindi-IndiaSuperhitsTop50_20261002022633.jpg',
        query: 'Hindi India Superhits Top 50',
      ),
      CuratedPlaylistInfo(
        id: '1139074020',
        title: 'Most Streamed Romance',
        subtitle: 'Top streamed soulful love melodies & duets',
        image: 'https://c.saavncdn.com/editorial/MostStreamedLoveSongs-Hindi_20260824045054.jpg',
        query: 'Most Streamed Love Songs Hindi',
      ),
      CuratedPlaylistInfo(
        id: '1142994012',
        title: 'Desi Hip-Hop Bangers',
        subtitle: 'High-octane Indian street rap & drill',
        image: 'https://c.saavncdn.com/editorial/DesiHipHop_20260912061540.jpg',
        query: 'Desi Hip Hop bangers Divine Seedhe Maut',
      ),
      CuratedPlaylistInfo(
        id: '1150239104',
        title: 'Late Night Chill Lo-Fi',
        subtitle: 'Deep focus instrumental chillhop & midnight acoustics',
        image: 'https://images.unsplash.com/photo-1518609878373-06d740f60d8b?w=800&auto=format&fit=crop&q=80',
        query: 'Hindi bollywood lofi midnight study chill',
      ),
      CuratedPlaylistInfo(
        id: '1149823101',
        title: '90s Golden Bollywood',
        subtitle: 'Nostalgic cassettes, Kumar Sanu, Alka Yagnik & Udit Narayan',
        image: 'https://images.unsplash.com/photo-1461360370896-922624d12aa1?w=800&auto=format&fit=crop&q=80',
        query: '90s evergreen bollywood hits kumar sanu',
      ),
      CuratedPlaylistInfo(
        id: '1148810239',
        title: 'Punjabi Party Energy',
        subtitle: 'Club anthems, bass heavy bhangra & trap rhythms',
        image: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=800&auto=format&fit=crop&q=80',
        query: 'latest punjabi party hits diljit karan aujla',
      ),
    ];
  }

  /// Get comprehensive Home Feed
  static Future<HomeFeedData> getHomeFeed() async {
    if (ConnectivityService.isOffline) {
      return HomeFeedData(
        hero: null,
        topArtists: getCuratedTopArtists(),
        curatedPlaylists: getCuratedPlaylists(),
        trendingCharts: [],
      );
    }
    final topArtists = await getTopArtists();
    final curatedPlaylists = getCuratedPlaylists();
    final allWeekly = await getCharts('weekly');
    final weeklySongs = allWeekly.take(20).toList();

    Song? hero;
    if (weeklySongs.isNotEmpty) {
      hero = weeklySongs.first;
    } else if (!ConnectivityService.isOffline) {
      final fallback = await search('Arijit Singh hits', limit: 5);
      if (fallback.isNotEmpty) hero = fallback.first;
    }

    return HomeFeedData(
      hero: hero,
      topArtists: topArtists,
      curatedPlaylists: curatedPlaylists,
      trendingCharts: weeklySongs,
    );
  }

  /// Fetch playlist details & full song list by playlist ID (e.g. Top 50 official charts)
  static Future<List<Song>> getPlaylistSongs(String listId) async {
    try {
      final uri = Uri.parse('$_apiBase?__call=playlist.getDetails&_format=json&_marker=0&api_version=4&ctx=web6dot0&listid=${Uri.encodeComponent(listId)}');
      final res = await _safeGet(uri, headers: {
        'cookie': _multiLangCookie,
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
      });

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rawList = data['list'] as List<dynamic>? ?? [];
        List<Song> songs = [];
        for (var item in rawList) {
          if (item is Map<String, dynamic>) {
            final song = _parseSong(item);
            if (song != null) songs.add(song);
          }
        }
        return songs;
      }
    } catch (_) {}
    return [];
  }

  /// Official Chart Playlist IDs mapping to JioSaavn verified chart channels
  static const Map<String, String> chartPlaylistMap = {
    'weekly': '1134543272', // Hindi: India Superhits Top 50 (Official Weekly Chart)
    'monthly': '1139074020', // Most Streamed Love Songs: Hindi (Monthly Chart)
    'trending': '110858205', // Trending Today (Daily Trending Top 50)
    'searched': '946682072', // Most Searched Songs - Hindi (Search Volume Chart)
    'nostalgia': '1167751266', // Hindi 1990s Top 50
    '2000s': '1167751270', // Hindi 2000s Top 50
  };

  /// Fetch categorized charts matching TabCharts.jsx
  static Future<List<Song>> getCharts(String categoryId) async {
    final playlistId = chartPlaylistMap[categoryId] ?? chartPlaylistMap['weekly']!;
    
    // First attempt: Official JioSaavn playlist details
    final playlistSongs = await getPlaylistSongs(playlistId);
    if (playlistSongs.isNotEmpty) {
      return playlistSongs;
    }

    // Dynamic search fallback if specific playlist ID is unreachable
    String fallbackQuery;
    switch (categoryId) {
      case 'monthly':
        fallbackQuery = 'Bollywood Romantic Hits';
        break;
      case 'trending':
        fallbackQuery = 'Trending Hindi Songs';
        break;
      case 'searched':
        fallbackQuery = 'Top Hindi Songs';
        break;
      case 'nostalgia':
        fallbackQuery = '90s Evergreen Bollywood Hits';
        break;
      case '2000s':
        fallbackQuery = '2000s Bollywood Hits';
        break;
      case 'weekly':
      default:
        fallbackQuery = 'Hindi Top 50';
        break;
    }
    return search(fallbackQuery, limit: 50);
  }

  /// 5-Vector Vibe Matrix Generator matching TabSmartFilter.jsx & vibeEngine.js
  static Future<List<Song>> generateSmartVibe({
    String language = 'any',
    String era = 'any',
    String mood = 'any',
    String genre = 'any',
    String artistSetup = 'any',
  }) async {
    final queries = <String>[];
    final langPrefix = (language != 'any') ? language : 'Hindi';

    // Genre
    final genreMap = {
      'hiphop': ['Desi Hip Hop', 'Hindi Rap', 'Seedhe Maut', 'DIVINE', 'Kalaastar'],
      'lofi': ['Hindi lofi', 'Bollywood lofi', 'Arijit Singh lofi', 'Midnight lofi'],
      'retropop': ['90s Bollywood hits', 'Kishore Kumar', 'R D Burman', 'Evergreen 90s'],
      'ghazal': ['Jagjit Singh ghazals', 'Pankaj Udhas', 'Sufi songs'],
      'acoustic': ['Prateek Kuhad', 'Anuv Jain', 'Mohit Chauhan acoustic'],
      'edm': ['Bollywood dance remix', 'EDM party hits', 'Desi club mix'],
    };
    if (genre != 'any' && genreMap.containsKey(genre)) {
      queries.addAll(genreMap[genre]!);
    }

    // Mood
    final moodMap = {
      'chill': ['Chill Hindi hits', 'Soulful Bollywood', 'Indie Hindi acoustic'],
      'latenight': ['Midnight Hindi songs', 'Late night melancholic Hindi'],
      'workout': ['Punjabi workout bangers', 'High energy Hindi dance', 'Gym motivation desi'],
      'melancholic': ['Arijit Singh sad songs', 'Heartbreak Hindi hits'],
      'focus': ['Instrumental study Hindi', 'Lo-Fi focus beats'],
      'party': ['Bollywood dance party', 'Punjabi party hits'],
    };
    if (mood != 'any' && moodMap.containsKey(mood)) {
      queries.addAll(moodMap[mood]!);
    }

    // Era
    final eraMap = {
      '90s': ['Kumar Sanu 90s', 'Udit Narayan Alka Yagnik 90s'],
      '2000s': ['2000s Bollywood hits', 'KK best songs', 'Sonu Nigam 2000s'],
      '2010s': ['Arijit Singh 2010s', 'Aashiqui 2 songs'],
      'recent': ['Latest Bollywood hits 2026', 'Trending Hindi 2026'],
    };
    if (era != 'any' && eraMap.containsKey(era)) {
      queries.addAll(eraMap[era]!);
    }

    // Artist Setup
    if (artistSetup == 'instrumental') {
      queries.addAll(['Bollywood instrumental', 'Hindi flute piano instrumental']);
    } else if (artistSetup == 'duet') {
      queries.addAll(['$langPrefix romantic duets', 'Udit Alka duets']);
    } else if (artistSetup == 'solo_female') {
      queries.addAll(['Shreya Ghoshal hits', 'Sunidhi Chauhan songs']);
    } else if (artistSetup == 'solo_male') {
      queries.addAll(['Arijit Singh hits', 'Sonu Nigam songs']);
    }

    if (queries.isEmpty) {
      queries.addAll([
        '$langPrefix trending hits',
        'Top Bollywood songs 2026',
        'Arijit Singh best hits',
        'Desi Top 50',
      ]);
    }

    queries.shuffle();
    final primaryQuery = queries.first;
    final results = await search(primaryQuery, limit: 35);
    results.shuffle(); // Contextual Fisher-Yates shuffle
    return results;
  }

  /// Station stream for Fun Zone matching static stations
  static Future<List<Song>> getStationSongs(FunStation station) async {
    final queries = List<String>.from(station.queries)..shuffle();
    List<Song> collected = [];
    for (var q in queries.take(3)) {
      final list = await search(q, limit: 20);
      for (var s in list) {
        if (!collected.any((existing) => existing.id == s.id)) {
          collected.add(s);
        }
      }
      if (collected.length >= 30) break;
    }
    collected.shuffle();
    return collected;
  }

  /// Curated Live Radio Stations matching TabRadio.jsx
  static List<Song> getCuratedRadioStations({String genre = 'all', String country = 'all'}) {
    final allStations = [
      Song(
        id: 'radio_mirchi_top20',
        title: 'Mirchi Top 20 Live',
        subtitle: 'India • MP3 128kbps',
        album: 'Live Radio Broadcast',
        duration: 0,
        image: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=400&auto=format&fit=crop&q=80',
        artists: ['Radio Mirchi', 'Bollywood'],
        primaryArtist: 'Radio Mirchi 98.3 FM',
        streamUrl: 'https://stream.zeno.fm/f3wvbbqmdg8uv',
        isLiveRadio: true,
        bitrate: '128kbps',
        radioCountry: 'IN',
        radioCodec: 'MP3',
      ),
      Song(
        id: 'radio_city_hindi',
        title: 'Radio City Hindi Hits',
        subtitle: 'India • AAC 96kbps',
        album: 'Bollywood Chartbusters',
        duration: 0,
        image: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=400&auto=format&fit=crop&q=80',
        artists: ['Radio City', 'Hindi FM'],
        primaryArtist: 'Radio City 91.1 FM',
        streamUrl: 'https://stream.zeno.fm/0r0xa792kwzuv',
        isLiveRadio: true,
        bitrate: '96kbps',
        radioCountry: 'IN',
        radioCodec: 'AAC',
      ),
      Song(
        id: 'radio_vividh_bharati',
        title: 'Vividh Bharati All India Radio',
        subtitle: 'India • MP3 128kbps',
        album: 'National Classic Broadcast',
        duration: 0,
        image: 'https://images.unsplash.com/photo-1524368535928-5b5e00ddc76b?w=400&auto=format&fit=crop&q=80',
        artists: ['AIR', 'National FM'],
        primaryArtist: 'All India Radio',
        streamUrl: 'https://air.pc.cdn.bitgravity.com/air/live/pbaudio001/playlist.m3u8',
        isLiveRadio: true,
        bitrate: '128kbps',
        radioCountry: 'IN',
        radioCodec: 'HLS/AAC',
      ),
      Song(
        id: 'radio_retro_bollywood',
        title: 'Retro Bollywood 90s & 80s',
        subtitle: 'India • MP3 128kbps',
        album: 'Golden Era Melodies',
        duration: 0,
        image: 'https://images.unsplash.com/photo-1461360370896-922624d12aa1?w=400&auto=format&fit=crop&q=80',
        artists: ['Kishore', 'R D Burman', 'Lata'],
        primaryArtist: 'Bollywood Classics FM',
        streamUrl: 'https://stream.zeno.fm/75kcy8pm51zuv',
        isLiveRadio: true,
        bitrate: '128kbps',
        radioCountry: 'IN',
        radioCodec: 'MP3',
      ),
      Song(
        id: 'radio_lofi_chill',
        title: 'Lofi Chillout Lounge',
        subtitle: 'Global • MP3 192kbps',
        album: 'Distraction-Free Beats',
        duration: 0,
        image: 'https://images.unsplash.com/photo-1518609878373-06d740f60d8b?w=400&auto=format&fit=crop&q=80',
        artists: ['Lo-Fi Beats', 'Chillhop'],
        primaryArtist: 'Aura Chill FM',
        streamUrl: 'https://stream.zeno.fm/f3wvbbqmdg8uv',
        isLiveRadio: true,
        bitrate: '192kbps',
        radioCountry: 'WW',
        radioCodec: 'MP3',
      ),
      Song(
        id: 'radio_global_top40',
        title: 'Global Top 40 Radio',
        subtitle: 'US • MP3 320kbps',
        album: 'Worldwide Chartbusters',
        duration: 0,
        image: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=400&auto=format&fit=crop&q=80',
        artists: ['Top 40', 'Pop Hits'],
        primaryArtist: 'World Hit Radio',
        streamUrl: 'https://stream.zeno.fm/0r0xa792kwzuv',
        isLiveRadio: true,
        bitrate: '320kbps',
        radioCountry: 'US',
        radioCodec: 'MP3',
      ),
    ];

    if (genre == 'all' && country == 'all') return allStations;

    return allStations.where((s) {
      bool matchesGenre = true;
      if (genre != 'all') {
        final g = genre.toLowerCase();
        matchesGenre = s.title.toLowerCase().contains(g) ||
            s.subtitle.toLowerCase().contains(g) ||
            s.album.toLowerCase().contains(g) ||
            s.artistDisplay.toLowerCase().contains(g);
      }
      bool matchesCountry = true;
      if (country != 'all') {
        matchesCountry = s.radioCountry?.toUpperCase() == country.toUpperCase();
      }
      return matchesGenre && matchesCountry;
    }).toList();
  }

  /// Live Radio search from RadioBrowser API
  static Future<List<Song>> searchRadioStations(String query, {String? tag, String? country}) async {
    try {
      String filterParams = 'limit=25&order=clickcount&reverse=true';
      if (query.trim().isNotEmpty) {
        filterParams += '&name=${Uri.encodeComponent(query.trim())}';
      }
      if (tag != null && tag != 'all') {
        filterParams += '&tag=${Uri.encodeComponent(tag)}';
      }
      if (country != null && country != 'all') {
        filterParams += '&countrycode=${Uri.encodeComponent(country)}';
      }

      final uri = Uri.parse('https://de1.api.radio-browser.info/json/stations/search?$filterParams');
      final res = await _safeGet(uri, timeout: const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        List<Song> songs = [];
        for (var raw in list) {
          final url = (raw['url_resolved'] ?? raw['url'])?.toString();
          if (url != null && url.startsWith('http')) {
            final name = (raw['name'] ?? 'Live Station').toString().trim();
            final countryName = (raw['country'] ?? 'Global').toString();
            final codec = (raw['codec'] ?? 'MP3').toString();
            final bitrate = (raw['bitrate'] ?? '128').toString();
            final favicon = (raw['favicon'] ?? '').toString();

            songs.add(
              Song(
                id: 'radio_${raw['stationuuid'] ?? raw['id'] ?? Random().nextInt(100000)}',
                title: name,
                subtitle: '$countryName • $codec ${bitrate}kbps',
                album: 'Live Radio Broadcast',
                duration: 0,
                image: favicon.startsWith('http')
                    ? favicon
                    : 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=400&auto=format&fit=crop&q=80',
                artists: [countryName, codec],
                primaryArtist: name,
                streamUrl: url,
                isLiveRadio: true,
                bitrate: '${bitrate}kbps',
                radioCountry: raw['countrycode']?.toString() ?? 'WW',
                radioCodec: codec,
              ),
            );
          }
        }
        if (songs.isNotEmpty) return songs;
      }
    } catch (_) {}
    return getCuratedRadioStations(genre: tag ?? 'all', country: country ?? 'all');
  }

  /// Normalize title to strip bracketed movie, remix, lofi, or feat tags for comparison
  static String normalizeTitle(String title) {
    var t = title.toLowerCase();
    t = t.replaceAll(RegExp(r'\s*[\(\[].*?[\)\]]'), '');
    t = t.replaceAll(RegExp(r'\s*-\s*.*$'), '');
    t = t.replaceAll(RegExp(r'[^a-z0-9]'), '');
    return t.trim();
  }

  /// Check whether two track titles refer to the same song (e.g. "Apna Bana Le" vs "Apna Bana Le (Lofi)")
  static bool isSameSongTitle(String title1, String title2) {
    final n1 = normalizeTitle(title1);
    final n2 = normalizeTitle(title2);
    if (n1.isEmpty || n2.isEmpty) return false;
    return n1 == n2;
  }

  /// True Machine Learning Recommendations for infinite radio loop
  static Future<List<Song>> getRecommendations(String songId, {String? artist, String? language}) async {
    // 1. First priority: JioSaavn Native ML Recommendation Engine
    try {
      final uri = Uri.parse('$_apiBase?__call=reco.getreco&api_version=4&_format=json&_marker=0&ctx=android&pid=${Uri.encodeComponent(songId)}');
      final res = await _safeGet(uri, headers: {
        'cookie': _multiLangCookie,
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
      });
      if (res.statusCode == 200) {
        final raw = jsonDecode(res.body);
        List<dynamic> list = [];
        if (raw is List) {
          list = raw;
        } else if (raw is Map<String, dynamic>) {
          list = (raw['results'] ?? raw['songs'] ?? raw['list']) as List<dynamic>? ?? [];
        }
        List<Song> songs = [];
        for (var item in list) {
          if (item is Map<String, dynamic>) {
            final s = _parseSong(item);
            if (s != null && s.id != songId) songs.add(s);
          }
        }
        if (songs.isNotEmpty) {
          songs.shuffle();
          return songs;
        }
      }
    } catch (_) {}

    // 2. Fallback: Related artist hits with deduplication
    String q = artist != null && artist.isNotEmpty ? '$artist hits' : 'top trending songs';
    final recs = await search(q, limit: 15);
    recs.shuffle();
    return recs;
  }

  /// Multi-Vector Smart Station Generator (Mood, Genre, Era & Peer Artist Flow)
  static Future<List<Song>> buildSmartStation(Song seedSong) async {
    final cleanSeedTitle = normalizeTitle(seedSong.title);
    final primaryArtist = seedSong.primaryArtist.isNotEmpty
        ? seedSong.primaryArtist
        : (seedSong.artists.isNotEmpty ? seedSong.artists.first : '');
    final lowerArtist = primaryArtist.toLowerCase();
    final lowerTitle = seedSong.title.toLowerCase();

    // 1. Identify Complementary Peer Artists & Mood Category
    List<String> peerArtists = [];
    String genreQuery = 'Bollywood hits';

    // A. Detect Desi Hip-Hop / Rap
    if (lowerArtist.contains('divine') ||
        lowerArtist.contains('seedhe maut') ||
        lowerArtist.contains('stan') ||
        lowerArtist.contains('raftaar') ||
        lowerArtist.contains('kr\$na') ||
        lowerTitle.contains('rap') ||
        lowerTitle.contains('gully')) {
      genreQuery = 'Desi Hip Hop rap hits';
      peerArtists = ['Divine', 'Seedhe Maut', 'MC Stan', 'Raftaar', 'KR\$NA', 'Karma'];
    }
    // B. Detect Punjabi Pop / Dance
    else if (lowerArtist.contains('diljit') ||
        lowerArtist.contains('karan aujla') ||
        lowerArtist.contains('ap dhillon') ||
        lowerArtist.contains('shubh') ||
        lowerArtist.contains('sidhu') ||
        lowerArtist.contains('amrinder') ||
        lowerArtist.contains('hardy') ||
        lowerArtist.contains('badshah') ||
        seedSong.language.toLowerCase() == 'punjabi') {
      genreQuery = 'latest punjabi party hits';
      peerArtists = ['Diljit Dosanjh', 'Karan Aujla', 'AP Dhillon', 'Shubh', 'Badshah', 'Amrinder Gill'];
    }
    // C. Detect Indie / Acoustic
    else if (lowerArtist.contains('anuv') ||
        lowerArtist.contains('kuhad') ||
        lowerArtist.contains('zaeden') ||
        lowerArtist.contains('jasleen royal') ||
        lowerTitle.contains('baarishein') ||
        lowerTitle.contains('acoustic') ||
        lowerTitle.contains('kasoor')) {
      genreQuery = 'indian indie acoustic chill';
      peerArtists = ['Anuv Jain', 'Prateek Kuhad', 'Jasleen Royal', 'Twin Strings', 'Zaeden'];
    }
    // D. Detect 90s / Retro Evergreen
    else if (lowerArtist.contains('kumar sanu') ||
        lowerArtist.contains('alka yagnik') ||
        lowerArtist.contains('udit narayan') ||
        lowerArtist.contains('kishore') ||
        lowerArtist.contains('lata') ||
        lowerArtist.contains('sonu nigam') ||
        lowerTitle.contains('90s') ||
        (seedSong.year != null && seedSong.year! <= 2005)) {
      genreQuery = '90s evergreen bollywood hits';
      peerArtists = ['Kumar Sanu', 'Alka Yagnik', 'Udit Narayan', 'Sonu Nigam', 'Kishore Kumar', 'Abhijeet'];
    }
    // E. Detect Bhojpuri Superhits
    else if (lowerArtist.contains('pawan') ||
        lowerArtist.contains('khesari') ||
        lowerArtist.contains('shilpi') ||
        lowerArtist.contains('silpi') ||
        lowerArtist.contains('kallu') ||
        lowerArtist.contains('arvind akela') ||
        lowerArtist.contains('pramod premi') ||
        lowerArtist.contains('ankush raja') ||
        lowerArtist.contains('ritesh pandey') ||
        lowerArtist.contains('gunjan') ||
        lowerArtist.contains('neelkamal') ||
        lowerTitle.contains('bhojpuri') ||
        seedSong.language.toLowerCase() == 'bhojpuri') {
      genreQuery = 'latest bhojpuri superhits pawan singh khesari lal';
      peerArtists = ['Pawan Singh', 'Khesari Lal Yadav', 'Shilpi Raj', 'Arvind Akela Kallu', 'Pramod Premi Yadav', 'Ritesh Pandey', 'Neelkamal Singh'];
    }
    // F. Detect Sufi / Ghazals
    else if (lowerArtist.contains('rahat') ||
        lowerArtist.contains('nusrat') ||
        lowerArtist.contains('jagjit') ||
        lowerArtist.contains('javed ali') ||
        lowerTitle.contains('ghazal') ||
        lowerTitle.contains('sufi')) {
      genreQuery = 'sufi ghazal love songs';
      peerArtists = ['Rahat Fateh Ali Khan', 'Nusrat Fateh Ali Khan', 'Jagjit Singh', 'Javed Ali'];
    }
    // G. Default Romantic / Soulful Bollywood
    else {
      genreQuery = 'most streamed love songs hindi';
      peerArtists = ['Arijit Singh', 'Shreya Ghoshal', 'Atif Aslam', 'Mohit Chauhan', 'Jasleen Royal', 'Vishal Mishra', 'Pritam', 'Darshan Raval'];
    }

    // Pick top 2 peer artists distinct from seed song's primary artist
    final distinctPeers = peerArtists.where((p) => !lowerArtist.contains(p.toLowerCase())).toList();
    final peer1 = distinctPeers.isNotEmpty ? distinctPeers[0] : 'Shreya Ghoshal';
    final peer2 = distinctPeers.length > 1 ? distinctPeers[1] : 'Atif Aslam';

    // 2. Fetch Multi-Vector Candidate Pools in Parallel
    final candidateFutures = await Future.wait([
      getRecommendations(seedSong.id, artist: primaryArtist, language: seedSong.language),
      search('$peer1 hits', limit: 10),
      search('$peer2 best songs', limit: 10),
      search(genreQuery, limit: 12),
    ]);

    final recoPool = candidateFutures[0];
    final peer1Pool = candidateFutures[1];
    final peer2Pool = candidateFutures[2];
    final genrePool = candidateFutures[3];

    // 3. Assemble Harmonic Wave & Title Deduplication
    final station = <Song>[seedSong];
    final seenTitles = <String>{cleanSeedTitle};
    final seenIds = <String>{seedSong.id};

    bool tryAddSong(Song s, {String? avoidArtist}) {
      if (seenIds.contains(s.id)) return false;
      final norm = normalizeTitle(s.title);
      if (norm.isEmpty || seenTitles.contains(norm)) return false;
      if (avoidArtist != null && s.primaryArtist.toLowerCase().contains(avoidArtist.toLowerCase())) {
        return false;
      }
      seenIds.add(s.id);
      seenTitles.add(norm);
      station.add(s);
      return true;
    }

    // Interleave complementary tracks to prevent single-artist flood
    int maxRounds = 8;
    for (int r = 0; r < maxRounds; r++) {
      if (r < recoPool.length) tryAddSong(recoPool[r], avoidArtist: station.last.primaryArtist);
      if (r < peer1Pool.length) tryAddSong(peer1Pool[r]);
      if (r < genrePool.length) tryAddSong(genrePool[r]);
      if (r < peer2Pool.length) tryAddSong(peer2Pool[r]);
      if (station.length >= 25) break;
    }

    // Fill remainder up to 25 from available pools if needed
    for (var pool in [recoPool, genrePool, peer1Pool, peer2Pool]) {
      for (var s in pool) {
        if (station.length >= 25) break;
        tryAddSong(s);
      }
    }

    return station;
  }

  static String _cleanForLyrics(String text) {
    var s = text;
    s = s.replaceAll(RegExp(r'\s*[\(\[][^()\[\]]*from[^()\[\]]*[\)\]]', caseSensitive: false), '');
    s = s.replaceAll(RegExp(r'\s*[\(\[][^()\[\]]*feat[^()\[\]]*[\)\]]', caseSensitive: false), '');
    s = s.replaceAll(RegExp(r'\s*-\s*(single|ep|remix|version|ost|soundtrack).*$', caseSensitive: false), '');
    s = s.replaceAll(RegExp(r'\s*[\(\[](remix|live|acoustic|slowed|reverb)[\)\]]', caseSensitive: false), '');
    return s.trim();
  }

  /// Synced lyrics / LRC engine (Dual-Engine: LRCLIB open-source synced + JioSaavn fallback)
  static Future<String?> getLyrics(
    String songId, {
    String? title,
    String? artist,
    String? album,
    int? duration,
  }) async {
    // 1. First priority: LRCLIB for line-by-line millisecond-accurate synchronized lyrics
    if (title != null && title.trim().isNotEmpty) {
      try {
        final cleanTitle = _cleanForLyrics(title);
        final cleanArtist = artist != null && artist.isNotEmpty ? _cleanForLyrics(artist.split(',').first) : '';

        var url = 'https://lrclib.net/api/get?track_name=${Uri.encodeComponent(cleanTitle)}';
        if (cleanArtist.isNotEmpty) {
          url += '&artist_name=${Uri.encodeComponent(cleanArtist)}';
        }
        if (duration != null && duration > 0) {
          url += '&duration=$duration';
        }

        final res = await _safeGet(
          Uri.parse(url),
          headers: {'User-Agent': 'AuraMusic/2.0 (OpenSource Audio Player)'},
        );

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final synced = data['syncedLyrics']?.toString();
          if (synced != null && synced.trim().isNotEmpty) {
            return synced;
          }
          final plain = data['plainLyrics']?.toString();
          if (plain != null && plain.trim().isNotEmpty) {
            return plain;
          }
        } else {
          // Fallback search on LRCLIB
          final searchUrl = 'https://lrclib.net/api/search?q=${Uri.encodeComponent('$cleanArtist $cleanTitle')}';
          final sRes = await _safeGet(
            Uri.parse(searchUrl),
            headers: {'User-Agent': 'AuraMusic/2.0'},
          );

          if (sRes.statusCode == 200) {
            final list = jsonDecode(sRes.body);
            if (list is List && list.isNotEmpty) {
              final first = list.first;
              final synced = first['syncedLyrics']?.toString();
              if (synced != null && synced.trim().isNotEmpty) {
                return synced;
              }
              final plain = first['plainLyrics']?.toString();
              if (plain != null && plain.trim().isNotEmpty) {
                return plain;
              }
            }
          }
        }
      } catch (_) {}
    }

    // 2. Secondary fallback: JioSaavn Lyrics API
    try {
      final uri = Uri.parse('$_apiBase?__call=lyrics.getLyrics&_format=json&_marker=0&api_version=4&ctx=web6dot0&lyrics_id=$songId');
      final res = await _safeGet(uri);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final lyrics = data['lyrics']?.toString();
        if (lyrics != null && lyrics.isNotEmpty) {
          return lyrics.replaceAll('<br>', '\n').replaceAll('&quot;', '"');
        }
      }
    } catch (_) {}
    return null;
  }
}
