// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Immersive Apple Music / Spotify Style Desktop Fullscreen Player

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/aura_image.dart';

class FullscreenPlayer extends StatefulWidget {
  final VoidCallback onClose;

  const FullscreenPlayer({super.key, required this.onClose});

  @override
  State<FullscreenPlayer> createState() => _FullscreenPlayerState();
}

class _FullscreenPlayerState extends State<FullscreenPlayer> {
  final FocusNode _focusNode = FocusNode();
  bool _showLyrics = false;
  String? _lyricsText;
  bool _isLoadingLyrics = false;
  String? _loadedLyricsSongId;
  double _volume = 1.0;

  @override
  void initState() {
    super.initState();
    _volume = AudioPlayerService.instance.volume;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _toggleLyrics(Song song) async {
    setState(() {
      _showLyrics = !_showLyrics;
    });

    if (_showLyrics && _loadedLyricsSongId != song.id) {
      setState(() {
        _isLoadingLyrics = true;
        _loadedLyricsSongId = song.id;
      });

      final lrc = await SaavnService.getLyrics(song.id);
      if (mounted) {
        setState(() {
          _lyricsText = lrc;
          _isLoadingLyrics = false;
        });
      }
    }
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        widget.onClose();
      } else if (event.logicalKey == LogicalKeyboardKey.space) {
        AudioPlayerService.instance.togglePlayPause();
      } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        AudioPlayerService.instance.next();
      } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        AudioPlayerService.instance.previous();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: AnimatedBuilder(
        animation: AudioPlayerService.instance,
        builder: (context, _) {
          final player = AudioPlayerService.instance;
          final song = player.currentSong;

          if (song == null) {
            return const SizedBox.shrink();
          }

          return Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              fit: StackFit.expand,
              children: [
                // Dynamic Ambient Blurred Artwork Background
                AuraImage(
                  image: song.image,
                  fit: BoxFit.cover,
                ),
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
                  child: Container(
                    color: Colors.black.withOpacity(0.72),
                  ),
                ),

                // Top Header Bar
                Positioned(
                  top: 28,
                  left: 36,
                  right: 36,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Brand & Now Playing Indicator
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF22D3EE),
                              boxShadow: [
                                BoxShadow(color: Color(0xFF22D3EE), blurRadius: 8, spreadRadius: 2),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'NOW PLAYING',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.0,
                              color: Color(0xFFD4D4D8),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0x33F43F5E),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0x66F43F5E)),
                            ),
                            child: Text(
                              song.isLiveRadio ? 'LIVE BROADCAST' : '320K LOSSLESS',
                              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFFF43F5E)),
                            ),
                          ),
                        ],
                      ),

                      // Right Controls: Lyrics Toggle & Exit Fullscreen (Esc)
                      Row(
                        children: [
                          if (!song.isLiveRadio)
                            IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _showLyrics ? const Color(0xFF22D3EE).withOpacity(0.25) : Colors.white.withOpacity(0.12),
                                  shape: BoxShape.circle,
                                  border: _showLyrics ? Border.all(color: const Color(0xFF22D3EE)) : null,
                                ),
                                child: Icon(
                                  Icons.lyrics_rounded,
                                  color: _showLyrics ? const Color(0xFF22D3EE) : Colors.white,
                                  size: 18,
                                ),
                              ),
                              tooltip: 'Toggle Lyrics View',
                              onPressed: () => _toggleLyrics(song),
                            ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.fullscreen_exit_rounded, color: Colors.white, size: 22),
                            ),
                            tooltip: 'Exit Fullscreen (Esc)',
                            onPressed: widget.onClose,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Main Content Body: Centered or Split with Lyrics
                Center(
                  child: Container(
                    constraints: BoxConstraints(maxWidth: _showLyrics ? 1040 : 620),
                    padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 60),
                    child: _showLyrics
                        ? Row(
                            children: [
                              // Left: Compact Player controls
                              Expanded(
                                flex: 5,
                                child: _buildPlayerContent(context, player, song, compact: true),
                              ),
                              const SizedBox(width: 48),

                              // Right: Apple Music style Synced Lyrics
                              Expanded(
                                flex: 6,
                                child: _buildLyricsView(),
                              ),
                            ],
                          )
                        : _buildPlayerContent(context, player, song, compact: false),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlayerContent(BuildContext context, AudioPlayerService player, Song song, {required bool compact}) {
    final double artSize = compact ? 260 : 340;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Large Artwork with Dynamic Ambient Shadow Glow
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: artSize,
          height: artSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF06B6D4).withOpacity(player.isPlaying ? 0.40 : 0.20),
                blurRadius: player.isPlaying ? 55 : 35,
                spreadRadius: player.isPlaying ? 2 : 0,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: AuraImage(
            image: song.image,
            fit: BoxFit.cover,
            borderRadius: BorderRadius.circular(24),
            placeholder: Container(
              color: const Color(0xFF1E2235),
              child: const Icon(Icons.music_note_rounded, size: 80, color: Color(0xFF22D3EE)),
            ),
          ),
        ),
        SizedBox(height: compact ? 22 : 36),

        // Song Title
        Text(
          song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: compact ? 22 : 28,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),

        // Artist & Album
        Text(
          '${song.artistDisplay} • ${song.album.isNotEmpty ? song.album : 'Single'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: compact ? 13 : 14.5,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.70),
          ),
        ),
        SizedBox(height: compact ? 20 : 30),

        // Seek Slider (hidden for Live Radio)
        if (!song.isLiveRadio) ...[
          Column(
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: const Color(0xFF22D3EE),
                  inactiveTrackColor: Colors.white.withOpacity(0.18),
                  thumbColor: Colors.white,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                ),
                child: Slider(
                  value: player.duration.inMilliseconds > 0
                      ? (player.position.inMilliseconds / player.duration.inMilliseconds).clamp(0.0, 1.0)
                      : 0.0,
                  onChanged: (val) {
                    final target = Duration(milliseconds: (val * player.duration.inMilliseconds).round());
                    player.seek(target);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_formatDuration(player.position), style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11.5, fontFamily: 'monospace')),
                    Text(_formatDuration(player.duration), style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11.5, fontFamily: 'monospace')),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 16 : 24),
        ],

        // Main Controls Row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: Icon(
                Icons.shuffle_rounded,
                size: 22,
                color: player.isShuffle ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.55),
              ),
              tooltip: 'Shuffle',
              onPressed: player.toggleShuffle,
            ),
            const SizedBox(width: 18),
            IconButton(
              icon: const Icon(Icons.skip_previous_rounded, size: 36, color: Colors.white),
              tooltip: 'Previous Track (Left Arrow)',
              onPressed: player.previous,
            ),
            const SizedBox(width: 18),
            GestureDetector(
              onTap: player.togglePlayPause,
              child: Container(
                width: 66,
                height: 66,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppTheme.auraGradient,
                  boxShadow: [
                    BoxShadow(color: Color(0x6606B6D4), blurRadius: 20, spreadRadius: 1),
                  ],
                ),
                child: Icon(
                  player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.black,
                  size: 38,
                ),
              ),
            ),
            const SizedBox(width: 18),
            IconButton(
              icon: const Icon(Icons.skip_next_rounded, size: 36, color: Colors.white),
              tooltip: 'Next Track (Right Arrow)',
              onPressed: player.next,
            ),
            const SizedBox(width: 18),
            IconButton(
              icon: Icon(
                player.loopMode == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                size: 22,
                color: player.loopMode != LoopMode.off ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.55),
              ),
              tooltip: 'Repeat Mode',
              onPressed: player.cycleLoopMode,
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Volume Bar
        SizedBox(
          width: 260,
          child: Row(
            children: [
              Icon(
                _volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                size: 18,
                color: Colors.white.withOpacity(0.6),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: Colors.white.withOpacity(0.8),
                    inactiveTrackColor: Colors.white.withOpacity(0.15),
                    thumbColor: Colors.white,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
                  ),
                  child: Slider(
                    value: _volume,
                    onChanged: (val) {
                      setState(() => _volume = val);
                      player.setVolume(val);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLyricsView() {
    if (_isLoadingLyrics) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF22D3EE)),
            ),
            SizedBox(height: 14),
            Text('Fetching synced lyrics...', style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 12)),
          ],
        ),
      );
    }

    if (_lyricsText == null || _lyricsText!.trim().isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lyrics_outlined, size: 48, color: Colors.white.withOpacity(0.3)),
            const SizedBox(height: 14),
            const Text(
              'No lyrics found for this track',
              style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'Lossless audio stream playing directly from live catalog',
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
            ),
          ],
        ),
      );
    }

    final lines = _lyricsText!.split('\n').where((l) => l.trim().isNotEmpty).toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: ListView.builder(
        itemCount: lines.length,
        itemBuilder: (context, idx) {
          final line = lines[idx];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              line,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.85),
                height: 1.4,
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatDuration(Duration d) {
    int m = d.inMinutes;
    int s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
