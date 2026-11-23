// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Mobile Apple Music Fullscreen Player Sheet with Synced Lyrics & Dual Download

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/storage_service.dart';
import '../widgets/aura_image.dart';
import 'apple_lyrics_view.dart';
import 'apple_track_menu.dart';
import 'queue_drawer.dart';

class MobilePlayerSheet extends StatefulWidget {
  final VoidCallback onClose;

  const MobilePlayerSheet({super.key, required this.onClose});

  @override
  State<MobilePlayerSheet> createState() => _MobilePlayerSheetState();
}

class _MobilePlayerSheetState extends State<MobilePlayerSheet> {
  bool _showLyrics = false;
  bool _showQueue = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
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
                filter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
                child: Container(
                  color: Colors.black.withOpacity(0.75),
                ),
              ),

              // Ambient Dynamic Lighting Orbs
              Positioned(
                top: -80,
                left: -40,
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFF43F5E).withOpacity(0.22),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 80,
                right: -40,
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF06B6D4).withOpacity(0.20),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Foreground Viewport
              SafeArea(
                child: Column(
                  children: [
                    // Top Drag Indicator & Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Column(
                        children: [
                          // Small Handle
                          Container(
                            width: 36,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 32),
                                onPressed: widget.onClose,
                              ),
                              Column(
                                children: [
                                  const Text(
                                    'PLAYING FROM PLAYLIST',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.5,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                  Text(
                                    song.album.isNotEmpty ? song.album : 'AuraMusic Live',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                icon: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 24),
                                onPressed: () => AppleTrackMenu.show(context, song),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Main Content (Artwork vs Lyrics vs Queue)
                    Expanded(
                      child: _showLyrics
                          ? AppleLyricsView(song: song)
                          : _showQueue
                              ? QueueDrawer(onClose: () => setState(() => _showQueue = false))
                              : _buildArtworkView(song),
                    ),

                    // Bottom Track Controls & Sliders
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                      child: Column(
                        children: [
                          // Track Title, Artist, Heart & Download
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      song.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      song.artistDisplay,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white.withOpacity(0.65),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  StorageService.isFavorite(song.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  color: StorageService.isFavorite(song.id) ? const Color(0xFFF43F5E) : Colors.white70,
                                  size: 24,
                                ),
                                onPressed: () async {
                                  await StorageService.toggleFavorite(song);
                                  setState(() {});
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.more_horiz_rounded, color: Colors.white70, size: 26),
                                tooltip: 'Options',
                                onPressed: () => AppleTrackMenu.show(context, song),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Scrubber & Duration Row
                          Column(
                            children: [
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3.5,
                                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                                  activeTrackColor: Colors.white,
                                  inactiveTrackColor: Colors.white.withOpacity(0.18),
                                  thumbColor: Colors.white,
                                ),
                                child: Slider(
                                  value: player.position.inSeconds.toDouble().clamp(
                                    0.0,
                                    player.duration.inSeconds > 0
                                        ? player.duration.inSeconds.toDouble()
                                        : 1.0,
                                  ),
                                  max: player.duration.inSeconds > 0
                                      ? player.duration.inSeconds.toDouble()
                                      : 1.0,
                                  onChanged: (val) {
                                    player.seek(Duration(seconds: val.toInt()));
                                  },
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      player.positionFormatted,
                                      style: TextStyle(fontSize: 11.5, color: Colors.white.withOpacity(0.55), fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      player.durationFormatted,
                                      style: TextStyle(fontSize: 11.5, color: Colors.white.withOpacity(0.55), fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          // Main Playback Controls
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.shuffle_rounded,
                                  color: player.isShuffle ? const Color(0xFF06B6D4) : Colors.white.withOpacity(0.4),
                                  size: 22,
                                ),
                                onPressed: player.toggleShuffle,
                              ),
                              IconButton(
                                icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 36),
                                onPressed: player.previous,
                              ),
                              // Glowing Center Play/Pause Pill
                              GestureDetector(
                                onTap: player.togglePlayPause,
                                child: Container(
                                  width: 66,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.white.withOpacity(0.25),
                                        blurRadius: 20,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: player.isBuffering
                                        ? const SizedBox(
                                            width: 28,
                                            height: 28,
                                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.black),
                                          )
                                        : Icon(
                                            player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                            size: 38,
                                            color: Colors.black,
                                          ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 36),
                                onPressed: player.next,
                              ),
                              IconButton(
                                icon: Icon(
                                  player.loopMode == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                                  color: player.loopMode != LoopMode.off ? const Color(0xFF06B6D4) : Colors.white.withOpacity(0.4),
                                  size: 22,
                                ),
                                onPressed: player.cycleLoopMode,
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          // Bottom Toggles: Synced Lyrics, Audio Output & Queue
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.lyrics_rounded,
                                  color: _showLyrics ? const Color(0xFF06B6D4) : Colors.white.withOpacity(0.5),
                                  size: 24,
                                ),
                                tooltip: 'Synced Lyrics',
                                onPressed: () {
                                  setState(() {
                                    _showLyrics = !_showLyrics;
                                    _showQueue = false;
                                  });
                                },
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.speaker_group_rounded, color: Color(0xFF06B6D4), size: 14),
                                    const SizedBox(width: 6),
                                    Text(
                                      song.isLiveRadio ? 'LIVE' : '320K HD',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white70,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.queue_music_rounded,
                                  color: _showQueue ? const Color(0xFF06B6D4) : Colors.white.withOpacity(0.5),
                                  size: 24,
                                ),
                                tooltip: 'Up Next Queue',
                                onPressed: () {
                                  setState(() {
                                    _showQueue = !_showQueue;
                                    _showLyrics = false;
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildArtworkView(Song song) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(28),
        constraints: const BoxConstraints(maxWidth: 320, maxHeight: 320),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.6),
              blurRadius: 36,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: AuraImage(
          image: song.image,
          fit: BoxFit.cover,
          borderRadius: BorderRadius.circular(24),
          placeholder: Container(
            color: const Color(0xFF1E293B),
            child: const Icon(Icons.album_rounded, size: 80, color: Colors.white24),
          ),
        ),
      ),
    );
  }
}
