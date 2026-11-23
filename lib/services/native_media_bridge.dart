// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Native Android MediaSession & Download Notification Bridge

import 'dart:io';
import 'package:flutter/services.dart';
import '../models/song_model.dart';
import 'audio_player_service.dart';

class NativeMediaBridge {
  static const MethodChannel _mediaChannel = MethodChannel('com.aurastudio.auramusic/media_controls');
  static const MethodChannel _downloadChannel = MethodChannel('com.aurastudio.auramusic/download_notification');

  static bool _initialized = false;

  static void init() {
    if (!Platform.isAndroid || _initialized) return;
    _initialized = true;

    _mediaChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onPlay':
          AudioPlayerService.instance.resume();
          break;
        case 'onPause':
          AudioPlayerService.instance.pause();
          break;
        case 'onTogglePlayPause':
          if (AudioPlayerService.instance.isPlaying) {
            AudioPlayerService.instance.pause();
          } else {
            AudioPlayerService.instance.resume();
          }
          break;
        case 'onNext':
          AudioPlayerService.instance.next();
          break;
        case 'onPrevious':
          AudioPlayerService.instance.previous();
          break;
        case 'onSeek':
          final posMs = call.arguments as int? ?? 0;
          AudioPlayerService.instance.seek(Duration(milliseconds: posMs));
          break;
      }
    });
  }

  static Future<void> updateMetadata(Song song, Duration duration) async {
    if (!Platform.isAndroid) return;
    try {
      await _mediaChannel.invokeMethod('updateMetadata', {
        'title': song.title,
        'artist': song.artistDisplay,
        'album': song.album,
        'durationMs': duration.inMilliseconds,
        'imageUrl': song.image,
      });
    } catch (_) {}
  }

  static Future<void> updatePlaybackState({
    required bool isPlaying,
    required Duration position,
    required Duration duration,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _mediaChannel.invokeMethod('updatePlaybackState', {
        'isPlaying': isPlaying,
        'positionMs': position.inMilliseconds,
        'durationMs': duration.inMilliseconds,
      });
    } catch (_) {}
  }

  static Future<void> stopNotification() async {
    if (!Platform.isAndroid) return;
    try {
      await _mediaChannel.invokeMethod('stopNotification');
    } catch (_) {}
  }

  static Future<void> showDownloadProgress({
    required int id,
    required String title,
    required int progress,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _downloadChannel.invokeMethod('showProgress', {
        'id': id,
        'title': title,
        'progress': progress,
      });
    } catch (_) {}
  }

  static Future<void> showDownloadComplete({
    required int id,
    required String title,
    required String message,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _downloadChannel.invokeMethod('showComplete', {
        'id': id,
        'title': title,
        'message': message,
      });
    } catch (_) {}
  }

  static Future<String?> saveToPublicMusic({
    required String title,
    required String artist,
    required String album,
    required String sourcePath,
    String? artSourcePath,
  }) async {
    if (!Platform.isAndroid) return null;
    try {
      final res = await _downloadChannel.invokeMethod('saveToPublicMusic', {
        'title': title,
        'artist': artist,
        'album': album,
        'sourcePath': sourcePath,
        'artSourcePath': artSourcePath,
      });
      return res as String?;
    } catch (_) {
      return null;
    }
  }
}
