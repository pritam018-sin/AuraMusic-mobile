// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - High Performance MediaKit Audio Player Engine

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import '../models/song_model.dart';
import '../ui/widgets/aura_toast.dart';
import 'connectivity_service.dart';
import 'download_service.dart';
import 'native_media_bridge.dart';
import 'saavn_service.dart';
import 'storage_service.dart';

enum LoopMode { off, all, one }

class AudioPlayerService extends ChangeNotifier {
  static final AudioPlayerService instance = AudioPlayerService._internal();

  AudioPlayerService._internal() {
    _initPlayer();
  }

  late final Player _player;

  // Queue & Track State
  List<Song> _queue = [];
  int _currentIndex = -1;
  Song? _currentSong;

  // Playback Modes
  bool _isShuffle = false;
  LoopMode _loopMode = LoopMode.off;
  double _volume = 1.0;
  bool _isMuted = false;
  double _lastVolumeBeforeMute = 1.0;

  // Streams State
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isCompletingTrack = false;

  // Track completion broadcast stream for auto-sliding reels and seamless background continuity
  final StreamController<Song> _trackCompletedController = StreamController<Song>.broadcast();
  Stream<Song> get onTrackCompletedStream => _trackCompletedController.stream;

  // Subscriptions
  final List<StreamSubscription> _subs = [];

  // Getters
  List<Song> get queue => _queue;
  int get currentIndex => _currentIndex;
  Song? get currentSong => _currentSong;
  bool get hasCurrentSong => _currentSong != null;
  bool get isShuffle => _isShuffle;
  LoopMode get loopMode => _loopMode;
  double get volume => _volume;
  bool get isMuted => _isMuted;
  Duration get position => _position;
  Duration get duration => _duration;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;

  String get positionFormatted {
    int m = _position.inMinutes;
    int s = _position.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  String get durationFormatted {
    if (_currentSong?.isLiveRadio == true) return 'LIVE';
    if (_duration.inSeconds <= 0) return _currentSong?.durationFormatted ?? '--:--';
    int m = _duration.inMinutes;
    int s = _duration.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _initPlayer() {
    _player = Player();

    _volume = StorageService.getVolume();
    _isShuffle = StorageService.getShuffle();
    _player.setVolume(_volume * 100);

    NativeMediaBridge.init();

    // Listen to player state streams
    _subs.add(_player.stream.position.listen((pos) {
      _position = pos;

      // When the new track has been playing for at least 1.5s, clear transition lock
      if (_isCompletingTrack && pos > const Duration(milliseconds: 1500)) {
        _isCompletingTrack = false;
      }

      // Pre-emptive screen-off / background transition watcher:
      // Only fire when song is truly near the end (> 10s total, position > 5s, remaining < 400ms)
      if (!_isCompletingTrack &&
          _duration.inSeconds > 10 &&
          _position > const Duration(seconds: 5) &&
          _position >= _duration - const Duration(milliseconds: 400)) {
        _onTrackCompleted();
      }
      notifyListeners();
    }));

    _subs.add(_player.stream.duration.listen((dur) {
      if (dur != Duration.zero) {
        _duration = dur;
        if (_currentSong != null) {
          NativeMediaBridge.updateMetadata(_currentSong!, _duration);
        }
        notifyListeners();
      }
    }));

    _subs.add(_player.stream.playing.listen((playing) {
      _isPlaying = playing;
      NativeMediaBridge.updatePlaybackState(
        isPlaying: _isPlaying,
        position: _position,
        duration: _duration,
      );
      notifyListeners();
    }));

    _subs.add(_player.stream.buffering.listen((buffering) {
      _isBuffering = buffering;
      notifyListeners();
    }));

    _subs.add(_player.stream.completed.listen((completed) {
      if (completed && !_isCompletingTrack) {
        _onTrackCompleted();
      }
    }));
  }

  Future<void> playSong(Song song, {List<Song>? contextQueue, int indexInQueue = -1}) async {
    _isCompletingTrack = true; // Lock completion events while new song loads
    _position = Duration.zero; // Immediately reset position so old track's position doesn't trigger completion
    _duration = Duration.zero; // Reset duration

    // 0. Auto-resolve local vault copy if song was downloaded offline
    Song effectiveSong = song;
    if (!effectiveSong.isLocal || effectiveSong.localPath == null || !File(effectiveSong.localPath!).existsSync()) {
      final vaultSongs = await DownloadService.getVaultSongs();
      for (final v in vaultSongs) {
        if (v.id == song.id && v.localPath != null && File(v.localPath!).existsSync()) {
          effectiveSong = v;
          break;
        }
      }
    }

    final isLocalAvailable = effectiveSong.isLocal &&
        effectiveSong.localPath != null &&
        File(effectiveSong.localPath!).existsSync();

    // Offline Guard: Never pass an unreachable online stream URL to native libmpv
    if (ConnectivityService.isOffline && !isLocalAvailable) {
      debugPrint('[AudioPlayerService] Offline: Cannot stream ${effectiveSong.title}');
      AuraToast.show(
        title: 'Track Not Available Offline',
        subtitle: 'Connect to internet or play from Downloaded Vault',
        icon: Icons.wifi_off_rounded,
        iconColor: const Color(0xFFF43F5E),
      );
      _isCompletingTrack = false;
      return;
    }

    if (contextQueue != null && contextQueue.length > 1) {
      // 1. Multi-track context (Album, Playlist, Chart, Genre Hub section):
      // Populate full queue preserving order
      final cleanQueue = <Song>[];
      final seenNormTitles = <String>{};
      int chosenIndex = 0;

      for (int i = 0; i < contextQueue.length; i++) {
        final s = contextQueue[i];
        final norm = SaavnService.normalizeTitle(s.title);
        if (norm.isNotEmpty && seenNormTitles.contains(norm) && s.id != effectiveSong.id) continue;
        if (norm.isNotEmpty) seenNormTitles.add(norm);
        cleanQueue.add(s);
        if (s.id == effectiveSong.id) {
          chosenIndex = cleanQueue.length - 1;
        }
      }

      _queue = cleanQueue;
      _currentIndex = chosenIndex;
    } else if (_queue.any((s) => s.id == effectiveSong.id)) {
      // 2. Advancing through existing queue (next, previous, queue drawer tap):
      // Keep entire queue intact! Just update index!
      _currentIndex = _queue.indexWhere((s) => s.id == effectiveSong.id);
    } else {
      // 3. Standalone single-song playback (Search tap, single song tap):
      // Start immediately with the chosen song, then asynchronously build a 25-track smart station if online
      _queue = [effectiveSong];
      _currentIndex = 0;
      if (!ConnectivityService.isOffline) {
        _buildStationForSong(effectiveSong);
      }
    }

    _currentSong = effectiveSong;
    StorageService.addRecent(effectiveSong);
    final estimatedDuration = Duration(seconds: effectiveSong.duration);
    NativeMediaBridge.updateMetadata(effectiveSong, estimatedDuration > Duration.zero ? estimatedDuration : _duration);
    notifyListeners();

    try {
      Media mediaSource;
      if (isLocalAvailable) {
        mediaSource = Media(File(effectiveSong.localPath!).uri.toString());
      } else {
        mediaSource = Media(effectiveSong.streamUrl);
      }

      await _player.open(mediaSource, play: true);
      NativeMediaBridge.updatePlaybackState(
        isPlaying: true,
        position: Duration.zero,
        duration: estimatedDuration > Duration.zero ? estimatedDuration : _duration,
      );
    } catch (e) {
      debugPrint('Playback error: $e');
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (_currentSong?.id == effectiveSong.id) {
          next();
        }
      });
    }

    // Safety fallback: allow track completion detection again after 3 seconds even if stream position event is delayed
    Future.delayed(const Duration(milliseconds: 3000), () {
      _isCompletingTrack = false;
    });

    if (!ConnectivityService.isOffline) {
      _checkAutoRefillQueue();
    }
  }

  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (_) {}
    _currentSong = null;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    NativeMediaBridge.stopNotification();
    notifyListeners();
  }

  Future<void> pause() async {
    await _player.pause();
    NativeMediaBridge.updatePlaybackState(
      isPlaying: false,
      position: _position,
      duration: _duration,
    );
  }

  Future<void> resume() async {
    await _player.play();
    NativeMediaBridge.updatePlaybackState(
      isPlaying: true,
      position: _position,
      duration: _duration,
    );
  }

  Future<void> togglePlayPause() async {
    if (_currentSong == null && _queue.isNotEmpty) {
      await playSong(_queue.first);
      return;
    }
    await _player.playOrPause();
  }

  // Sleep Timer with Gradual Volume Fade-Out
  Timer? _sleepTimer;
  DateTime? _sleepTimerEndTime;

  int? get sleepTimerRemainingMinutes {
    if (_sleepTimerEndTime == null) return null;
    final diff = _sleepTimerEndTime!.difference(DateTime.now()).inMinutes;
    return diff >= 0 ? diff : 0;
  }

  void startSleepTimer(int minutes) {
    cancelSleepTimer();
    _sleepTimerEndTime = DateTime.now().add(Duration(minutes: minutes));
    _sleepTimer = Timer(Duration(minutes: minutes), () async {
      try {
        // Smooth 5-second gradual fade-out
        for (int i = 10; i >= 0; i--) {
          await Future.delayed(const Duration(milliseconds: 400));
          await _player.setVolume((_volume * (i / 10.0)) * 100.0);
        }
        await pause();
        await _player.setVolume(_volume * 100.0);
      } catch (_) {}
      cancelSleepTimer();
    });
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTimerEndTime = null;
    notifyListeners();
  }

  Future<void> seek(Duration target) async {
    await _player.seek(target);
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;

    if (_loopMode == LoopMode.one && _currentSong != null) {
      await seek(Duration.zero);
      await _player.play();
      return;
    }

    int nextIndex = _currentIndex + 1;
    if (nextIndex >= _queue.length) {
      if (_loopMode == LoopMode.all) {
        nextIndex = 0;
      } else {
        // Trigger auto-refill if at end
        await _autoRefillAndPlayNext();
        return;
      }
    }

    _currentIndex = nextIndex;
    await playSong(_queue[_currentIndex]);
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    int prevIndex = _currentIndex - 1;
    if (prevIndex < 0) {
      prevIndex = _queue.length - 1;
    }
    _currentIndex = prevIndex;
    await playSong(_queue[_currentIndex]);
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    StorageService.setShuffle(_isShuffle);

    if (_isShuffle && _queue.isNotEmpty) {
      final current = _currentSong;
      final rest = _queue.where((s) => s.id != current?.id).toList()..shuffle();
      _queue = [?current, ...rest];
      _currentIndex = 0;
    }
    notifyListeners();
  }

  void cycleLoopMode() {
    switch (_loopMode) {
      case LoopMode.off:
        _loopMode = LoopMode.all;
        break;
      case LoopMode.all:
        _loopMode = LoopMode.one;
        break;
      case LoopMode.one:
        _loopMode = LoopMode.off;
        break;
    }
    notifyListeners();
  }

  Future<void> setVolume(double val) async {
    _volume = val.clamp(0.0, 1.0);
    _isMuted = _volume == 0.0;
    await _player.setVolume(_volume * 100);
    StorageService.setVolume(_volume);
    notifyListeners();
  }

  void toggleMute() {
    if (_isMuted) {
      setVolume(_lastVolumeBeforeMute > 0 ? _lastVolumeBeforeMute : 0.8);
      _isMuted = false;
    } else {
      _lastVolumeBeforeMute = _volume;
      setVolume(0.0);
      _isMuted = true;
    }
    notifyListeners();
  }

  void addToQueue(Song song) {
    _queue.add(song);
    notifyListeners();
  }

  void playNext(Song song) => insertNextInQueue(song);

  void insertNextInQueue(Song song) {
    if (_currentIndex >= 0 && _currentIndex < _queue.length) {
      _queue.insert(_currentIndex + 1, song);
    } else {
      _queue.add(song);
    }
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
    if (index == _currentIndex) {
      next();
    }
    _queue.removeAt(index);
    if (index < _currentIndex) {
      _currentIndex--;
    }
    notifyListeners();
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _queue.length || newIndex < 0 || newIndex > _queue.length) return;
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final song = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, song);

    // Keep _currentIndex pointing to the currently active song
    if (_currentSong != null) {
      _currentIndex = _queue.indexWhere((s) => s.id == _currentSong!.id);
    }
    notifyListeners();
  }

  void moveQueueItem(int index, bool moveUp) {
    if (moveUp && index > 0) {
      reorderQueue(index, index - 1);
    } else if (!moveUp && index < _queue.length - 1) {
      reorderQueue(index, index + 2);
    }
  }

  void clearQueue() {
    _queue.clear();
    _currentIndex = -1;
    _currentSong = null;
    _player.stop();
    notifyListeners();
  }

  void toggleFavoriteCurrent() {
    if (_currentSong == null) return;
    final id = _currentSong!.id;
    if (StorageService.isFavorite(id)) {
      StorageService.removeFavorite(id);
      _currentSong!.isFavorite = false;
    } else {
      StorageService.saveFavorite(_currentSong!);
      _currentSong!.isFavorite = true;
    }
    notifyListeners();
  }

  DateTime _lastCompletionTime = DateTime.fromMillisecondsSinceEpoch(0);

  void _onTrackCompleted() {
    final now = DateTime.now();
    if (now.difference(_lastCompletionTime).inMilliseconds < 2500) {
      // Debounce duplicate triggers within 2.5 seconds
      return;
    }
    _lastCompletionTime = now;
    _isCompletingTrack = true;

    if (_currentSong != null) {
      _trackCompletedController.add(_currentSong!);
    }
    if (_loopMode == LoopMode.one) {
      seek(Duration.zero);
      _player.play();
      Future.delayed(const Duration(milliseconds: 1500), () {
        _isCompletingTrack = false;
      });
    } else {
      next();
    }
  }

  Future<void> _buildStationForSong(Song seedSong) async {
    if (ConnectivityService.isOffline) return;
    try {
      final station = await SaavnService.buildSmartStation(seedSong);
      if (_currentSong?.id == seedSong.id && station.isNotEmpty) {
        final cleanStation = <Song>[seedSong];
        final seenNormTitles = <String>{SaavnService.normalizeTitle(seedSong.title)};

        for (var s in station) {
          if (s.id == seedSong.id) continue;
          final norm = SaavnService.normalizeTitle(s.title);
          if (norm.isNotEmpty && seenNormTitles.contains(norm)) continue;
          if (norm.isNotEmpty) seenNormTitles.add(norm);
          cleanStation.add(s);
        }

        _queue = cleanStation;
        _currentIndex = 0;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error building smart station: $e');
    }
  }

  Future<void> _checkAutoRefillQueue() async {
    if (ConnectivityService.isOffline) return;
    // If fewer than 4 songs left in queue, fetch next batch to ensure infinite music
    if (_queue.length - _currentIndex <= 4 && _currentSong != null) {
      final station = await SaavnService.buildSmartStation(_currentSong!);
      final newSongs = station.where((r) =>
        r.id != _currentSong!.id &&
        !_queue.any((q) => q.id == r.id || SaavnService.isSameSongTitle(q.title, r.title))
      ).toList();
      if (newSongs.isNotEmpty) {
        _queue.addAll(newSongs);
        notifyListeners();
      }
    }
  }

  Future<void> _autoRefillAndPlayNext() async {
    if (ConnectivityService.isOffline) {
      if (_queue.isNotEmpty) {
        _currentIndex = 0;
        await playSong(_queue[0]);
      }
      return;
    }
    if (_currentSong != null) {
      try {
        final station = await SaavnService.buildSmartStation(_currentSong!);
        final newSongs = station.where((r) =>
          r.id != _currentSong!.id &&
          !_queue.any((q) => q.id == r.id || SaavnService.isSameSongTitle(q.title, r.title))
        ).toList();
        if (newSongs.isNotEmpty) {
          _queue.addAll(newSongs);
          _currentIndex++;
          await playSong(_queue[_currentIndex]);
          return;
        }
      } catch (e) {
        debugPrint('Auto-refill error: $e');
      }
    }
    if (_queue.isNotEmpty) {
      _currentIndex = 0;
      await playSong(_queue[0]);
    }
  }

  @override
  void dispose() {
    for (var s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
