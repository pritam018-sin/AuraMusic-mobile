// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Dual-Mode Audio Downloader (In-App Vault + Public Local Storage)

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/song_model.dart';
import 'id3_tagger.dart';
import 'native_media_bridge.dart';

enum DownloadTarget { vault, localStorage }

class DownloadService {
  static final Set<String> _activeDownloads = {};
  static final ValueNotifier<Map<String, double>> downloadProgress = ValueNotifier({});

  static bool isDownloading(String songId) => _activeDownloads.contains(songId);

  // ---------------------------------------------------------------------------
  // 1. IN-APP VAULT STORAGE (App-Private Sandbox Offline Cache)
  // ---------------------------------------------------------------------------

  static Future<Directory> _getVaultDirectory() async {
    if (Platform.isAndroid) {
      final vaultDir = Directory('/data/user/0/com.aurastudio.auramusic/app_flutter/vault');
      if (!vaultDir.existsSync()) {
        vaultDir.createSync(recursive: true);
      }
      return vaultDir;
    }
    final appDir = await getApplicationDocumentsDirectory();
    final vaultDir = Directory('${appDir.path}${Platform.pathSeparator}vault');
    if (!vaultDir.existsSync()) {
      vaultDir.createSync(recursive: true);
    }
    return vaultDir;
  }

  static Future<Directory> _getTempDirectory() async {
    if (Platform.isAndroid) {
      final tempDir = Directory('/data/user/0/com.aurastudio.auramusic/cache');
      if (!tempDir.existsSync()) {
        tempDir.createSync(recursive: true);
      }
      return tempDir;
    }
    return await getTemporaryDirectory();
  }

  static Future<File> _getVaultIndexFile() async {
    final dir = await _getVaultDirectory();
    return File('${dir.path}${Platform.pathSeparator}vault_index.json');
  }

  /// Check if a song is already downloaded in In-App Vault
  static Future<bool> isSongInVault(String songId) async {
    final songs = await getVaultSongs();
    return songs.any((s) => s.id == songId);
  }

  /// Retrieve all songs saved in the offline vault
  static Future<List<Song>> getVaultSongs() async {
    try {
      final indexFile = await _getVaultIndexFile();
      if (!indexFile.existsSync()) return [];

      final jsonStr = await indexFile.readAsString();
      if (jsonStr.trim().isEmpty) return [];

      final List<dynamic> list = jsonDecode(jsonStr);
      List<Song> songs = [];
      final vaultDir = await _getVaultDirectory();
      bool needsSave = false;

      for (var item in list) {
        if (item is Map<String, dynamic>) {
          var s = Song.fromJson(item);
          if (s.localPath != null && File(s.localPath!).existsSync()) {
            final f = File(s.localPath!);
            // Auto-heal: If file starts with corrupted ID3 header on MP4 container, strip it
            try {
              final bytes = f.readAsBytesSync();
              if (bytes.length >= 10 && bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33) {
                final b6 = bytes[6] & 0x7F;
                final b7 = bytes[7] & 0x7F;
                final b8 = bytes[8] & 0x7F;
                final b9 = bytes[9] & 0x7F;
                final tagSize = 10 + ((b6 << 21) | (b7 << 14) | (b8 << 7) | b9);
                if (tagSize < bytes.length) {
                  f.writeAsBytesSync(bytes.sublist(tagSize));
                  debugPrint('Auto-healed corrupted vault track: ${f.path}');
                }
              }
            } catch (_) {}

            final artFile = File('${vaultDir.path}${Platform.pathSeparator}${s.id}.jpg');
            if (artFile.existsSync() && s.image.startsWith('http')) {
              s = s.copyWith(image: artFile.path);
              needsSave = true;
            }
            songs.add(s);
          }
        }
      }

      if (needsSave) {
        indexFile.writeAsString(jsonEncode(songs.map((s) => s.toJson()).toList()));
      }

      return songs;
    } catch (_) {
      return [];
    }
  }

  /// Delete track from In-App Vault
  static Future<bool> deleteFromVault(String songId) async {
    try {
      final vaultDir = await _getVaultDirectory();
      final audioExts = ['m4a', 'mp3', 'aac'];
      for (var ext in audioExts) {
        final f = File('${vaultDir.path}${Platform.pathSeparator}$songId.$ext');
        if (f.existsSync()) {
          try {
            f.deleteSync();
          } catch (_) {}
        }
      }
      final artFile = File('${vaultDir.path}${Platform.pathSeparator}$songId.jpg');
      if (artFile.existsSync()) {
        try {
          artFile.deleteSync();
        } catch (_) {}
      }

      // Update vault index file
      final indexFile = await _getVaultIndexFile();
      if (indexFile.existsSync()) {
        final jsonStr = await indexFile.readAsString();
        if (jsonStr.trim().isNotEmpty) {
          final List<dynamic> list = jsonDecode(jsonStr);
          final updated = list.where((item) => item is Map && item['id'] != songId).toList();
          await indexFile.writeAsString(jsonEncode(updated));
        }
      }
      return true;
    } catch (e) {
      debugPrint('Error deleting vault song: $e');
      return false;
    }
  }

  /// Download track to In-App Vault with offline metadata
  static Future<File?> downloadToVault(Song song, {Function(double progress)? onProgress}) async {
    if (song.streamUrl.isEmpty || song.isLiveRadio) return null;
    if (_activeDownloads.contains(song.id)) return null;

    _activeDownloads.add(song.id);
    downloadProgress.value = {...downloadProgress.value, song.id: 0.0};

    try {
      final vaultDir = await _getVaultDirectory();

      // Ensure https URL for JioSaavn CDN
      String streamUrl = song.streamUrl;
      if (streamUrl.startsWith('http://')) {
        streamUrl = streamUrl.replaceFirst('http://', 'https://');
      }

      final isAac = streamUrl.contains('.mp4') || streamUrl.contains('.m4a') || streamUrl.contains('aac.');
      final ext = isAac ? 'm4a' : 'mp3';
      final audioFile = File('${vaultDir.path}${Platform.pathSeparator}${song.id}.$ext');

      final uri = Uri.parse(streamUrl);
      final client = http.Client();
      final request = http.Request('GET', uri);
      request.headers['User-Agent'] = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36';
      request.headers['Accept'] = '*/*';

      final response = await client.send(request);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final totalBytes = response.contentLength ?? 0;
        int receivedBytes = 0;
        final sink = audioFile.openWrite();

        await for (final chunk in response.stream) {
          sink.add(chunk);
          receivedBytes += chunk.length;
          if (totalBytes > 0) {
            final p = receivedBytes / totalBytes;
            downloadProgress.value = {...downloadProgress.value, song.id: p};
            onProgress?.call(p);
            NativeMediaBridge.showDownloadProgress(
              id: song.id.hashCode,
              title: song.title,
              progress: (p * 100).toInt(),
            );
          }
        }

        await sink.flush();
        await sink.close();

        // Download album artwork thumbnail locally for instant offline rendering
        String localImage = song.image;
        if (song.image.isNotEmpty) {
          try {
            final artFile = File('${vaultDir.path}${Platform.pathSeparator}${song.id}.jpg');
            String artUrl = song.image
                .replaceAll('150x150', '500x500')
                .replaceAll('50x50', '500x500');
            if (artUrl.startsWith('http://')) {
              artUrl = artUrl.replaceFirst('http://', 'https://');
            }
            if (artUrl.startsWith('https://')) {
              final imgRes = await http.get(
                Uri.parse(artUrl),
                headers: {
                  'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                  'Accept': 'image/*',
                },
              );
              if (imgRes.statusCode == 200 && imgRes.bodyBytes.isNotEmpty) {
                await artFile.writeAsBytes(imgRes.bodyBytes);
                localImage = artFile.path;
              }
            } else if (File(artUrl).existsSync()) {
              localImage = artUrl;
            }
          } catch (e) {
            debugPrint('Error saving vault artwork: $e');
          }
        }

        // Save metadata entry in vault index (clean container with intact headers)
        final vaultSong = song.copyWith(
          isLocal: true,
          localPath: audioFile.path,
          image: localImage,
          format: ext.toUpperCase(),
        );

        final currentVault = await getVaultSongs();
        currentVault.removeWhere((s) => s.id == song.id);
        currentVault.insert(0, vaultSong);

        final indexFile = await _getVaultIndexFile();
        await indexFile.writeAsString(jsonEncode(currentVault.map((s) => s.toJson()).toList()));

        NativeMediaBridge.showDownloadComplete(
          id: song.id.hashCode,
          title: song.title,
          message: 'Saved to Vault (Offline)',
        );

        return audioFile;
      }
    } catch (e) {
      debugPrint('downloadToVault error: $e');
    } finally {
      _activeDownloads.remove(song.id);
      final map = {...downloadProgress.value};
      map.remove(song.id);
      downloadProgress.value = map;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 2. LOCAL PHONE STORAGE (Public Music / Downloads directory)
  // ---------------------------------------------------------------------------

  /// Download track to Public Phone Music storage as clean 320kbps MP3
  static Future<File?> downloadToLocalStorage(Song song, {Function(double progress)? onProgress}) async {
    if (song.streamUrl.isEmpty || song.isLiveRadio) return null;
    if (_activeDownloads.contains(song.id)) return null;

    _activeDownloads.add(song.id);
    downloadProgress.value = {...downloadProgress.value, song.id: 0.0};

    try {
      // 1. Download audio stream to temporary file first
      final tempDir = await _getTempDirectory();

      String streamUrl = song.streamUrl;
      if (streamUrl.startsWith('http://')) {
        streamUrl = streamUrl.replaceFirst('http://', 'https://');
      }

      final isAac = streamUrl.contains('.mp4') || streamUrl.contains('.m4a') || streamUrl.contains('aac.');
      final ext = isAac ? 'm4a' : 'mp3';
      final tempAudioFile = File('${tempDir.path}${Platform.pathSeparator}dl_${song.id}.$ext');

      final uri = Uri.parse(streamUrl);
      final client = http.Client();
      final request = http.Request('GET', uri);
      request.headers['User-Agent'] = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36';
      request.headers['Accept'] = '*/*';

      final response = await client.send(request);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final totalBytes = response.contentLength ?? 0;
        int receivedBytes = 0;
        final sink = tempAudioFile.openWrite();

        await for (final chunk in response.stream) {
          sink.add(chunk);
          receivedBytes += chunk.length;
          if (totalBytes > 0) {
            final p = receivedBytes / totalBytes;
            downloadProgress.value = {...downloadProgress.value, song.id: p};
            onProgress?.call(p);
            NativeMediaBridge.showDownloadProgress(
              id: song.id.hashCode,
              title: song.title,
              progress: (p * 100).toInt(),
            );
          }
        }

        await sink.flush();
        await sink.close();

        // 2. Fetch high-res artwork bytes for companion file and tagging
        File? tempArtFile;
        if (song.image.isNotEmpty) {
          try {
            tempArtFile = File('${tempDir.path}${Platform.pathSeparator}dl_${song.id}.jpg');
            String artUrl = song.image
                .replaceAll('150x150', '500x500')
                .replaceAll('50x50', '500x500');
            if (artUrl.startsWith('http://')) {
              artUrl = artUrl.replaceFirst('http://', 'https://');
            }
            if (artUrl.startsWith('https://')) {
              final imgRes = await http.get(
                Uri.parse(artUrl),
                headers: {
                  'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                  'Accept': 'image/*',
                },
              );
              if (imgRes.statusCode == 200 && imgRes.bodyBytes.isNotEmpty) {
                await tempArtFile.writeAsBytes(imgRes.bodyBytes);
              }
            } else if (File(artUrl).existsSync()) {
              await tempArtFile.writeAsBytes(await File(artUrl).readAsBytes());
            }
          } catch (e) {
            debugPrint('Error fetching artwork for local export: $e');
          }
        }

        // 3. Only embed ID3 if format is pure MP3 (keep MP4/M4A containers intact)
        if (!isAac) {
          try {
            Uint8List? artBytes;
            if (tempArtFile != null && tempArtFile.existsSync()) {
              artBytes = await tempArtFile.readAsBytes();
            }
            final rawBytes = await tempAudioFile.readAsBytes();
            final taggedBytes = Id3Tagger.embedMetadata(
              mp3Bytes: rawBytes,
              title: song.title,
              artist: song.primaryArtist.isNotEmpty ? song.primaryArtist : song.subtitle,
              album: song.album,
              year: song.year,
              artworkBytes: artBytes,
            );
            await tempAudioFile.writeAsBytes(taggedBytes);
          } catch (e) {
            debugPrint('Error embedding ID3 in local MP3: $e');
          }
        }

        // 4. Export to public storage
        if (Platform.isAndroid) {
          // Use native MediaStore bridge for Android 10-15 Scoped Storage compatibility
          final publicUri = await NativeMediaBridge.saveToPublicMusic(
            title: song.title,
            artist: song.primaryArtist,
            album: song.album,
            sourcePath: tempAudioFile.path,
            artSourcePath: (tempArtFile != null && tempArtFile.existsSync()) ? tempArtFile.path : null,
          );

          NativeMediaBridge.showDownloadComplete(
            id: song.id.hashCode,
            title: song.title,
            message: 'Saved to Music / AuraMusic',
          );

          if (publicUri != null) {
            return File(publicUri);
          }
          return tempAudioFile;
        } else {
          // Desktop (Windows / macOS / Linux)
          final userProfile = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '';
          final desktopDir = Directory(userProfile.isNotEmpty ? '$userProfile\\Downloads\\AuraMusic' : 'AuraMusic');
          if (!desktopDir.existsSync()) desktopDir.createSync(recursive: true);

          final cleanTitle = song.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
          final cleanArtist = song.primaryArtist.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
          final targetFileName = cleanArtist.isNotEmpty ? '$cleanArtist - $cleanTitle.$ext' : '$cleanTitle.$ext';
          final finalFile = File('${desktopDir.path}${Platform.pathSeparator}$targetFileName');

          await tempAudioFile.copy(finalFile.path);

          // Also save companion poster on desktop
          if (tempArtFile != null && tempArtFile.existsSync()) {
            final artTargetName = cleanArtist.isNotEmpty ? '$cleanArtist - $cleanTitle.jpg' : '$cleanTitle.jpg';
            await tempArtFile.copy('${desktopDir.path}${Platform.pathSeparator}$artTargetName');
          }

          NativeMediaBridge.showDownloadComplete(
            id: song.id.hashCode,
            title: song.title,
            message: 'Saved to Downloads / AuraMusic',
          );

          return finalFile;
        }
      }
    } catch (e) {
      debugPrint('downloadToLocalStorage error: $e');
    } finally {
      _activeDownloads.remove(song.id);
      final map = {...downloadProgress.value};
      map.remove(song.id);
      downloadProgress.value = map;
    }
    return null;
  }

  /// Backward compatibility alias
  static Future<File?> downloadSong(Song song, {Function(double progress)? onProgress}) {
    return downloadToLocalStorage(song, onProgress: onProgress);
  }
}
