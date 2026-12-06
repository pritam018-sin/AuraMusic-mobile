// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Styled Playlist Detail View

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';
import '../widgets/aura_loader.dart';

class PlaylistDetailView extends StatefulWidget {
  final CuratedPlaylistInfo playlist;
  final VoidCallback onBack;

  const PlaylistDetailView({
    super.key,
    required this.playlist,
    required this.onBack,
  });

  @override
  State<PlaylistDetailView> createState() => _PlaylistDetailViewState();
}

class _PlaylistDetailViewState extends State<PlaylistDetailView> {
  List<Song> _songs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    setState(() => _isLoading = true);

    // 1. Try fetching via official playlist ID
    List<Song> tracks = await SaavnService.getPlaylistSongs(widget.playlist.id);

    // 2. If empty, fall back to high-quality query search
    if (tracks.isEmpty) {
      tracks = await SaavnService.search(widget.playlist.query, limit: 40);
    }

    if (mounted) {
      setState(() {
        _songs = tracks;
        _isLoading = false;
      });
    }
  }

  void _playAll() {
    if (_songs.isNotEmpty) {
      AudioPlayerService.instance.playSong(_songs.first, contextQueue: _songs, indexInQueue: 0);
    }
  }

  void _shuffle() {
    if (_songs.isNotEmpty) {
      final shuffled = List<Song>.from(_songs)..shuffle();
      AudioPlayerService.instance.playSong(shuffled.first, contextQueue: shuffled, indexInQueue: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 650;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _isLoading
          ? const Center(child: AuraLoader(size: 52, label: 'Loading playlist...'))
          : CustomScrollView(
              slivers: [
                // Top App Bar
                SliverAppBar(
                  pinned: true,
                  backgroundColor: const Color(0xFF090A10).withOpacity(0.92),
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: widget.onBack,
                  ),
                  title: Text(
                    widget.playlist.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),

                // Hero Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 36, vertical: 16),
                    child: Column(
                      children: [
                        // Cover Art with Shadow
                        Container(
                          width: isMobile ? 180 : 220,
                          height: isMobile ? 180 : 220,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF06B6D4).withOpacity(0.25),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: AuraImage(
                              image: widget.playlist.image,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Title & Subtitle
                        Text(
                          widget.playlist.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isMobile ? 20 : 24,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.playlist.subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.6),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_songs.length} Tracks',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF06B6D4)),
                        ),
                        const SizedBox(height: 18),

                        // Action Buttons: Play All + Shuffle
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton.icon(
                              onPressed: _songs.isNotEmpty ? _playAll : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF06B6D4),
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded, size: 22),
                              label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: _songs.isNotEmpty ? _shuffle : null,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(color: Colors.white.withOpacity(0.18)),
                                backgroundColor: Colors.white.withOpacity(0.06),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                              ),
                              icon: const Icon(Icons.shuffle_rounded, size: 20, color: Color(0xFF06B6D4)),
                              label: const Text('Shuffle', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Divider(color: Colors.white.withOpacity(0.08), height: 1),
                      ],
                    ),
                  ),
                ),

                // Tracklist
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 6),
                  sliver: ListenableBuilder(
                    listenable: AudioPlayerService.instance,
                    builder: (context, _) {
                      final player = AudioPlayerService.instance;
                      return SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final song = _songs[index];
                            final isCurrent = player.currentSong?.id == song.id;
                            final isPlaying = isCurrent && player.isPlaying;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              decoration: BoxDecoration(
                                color: isCurrent ? const Color(0xFF06B6D4).withOpacity(0.12) : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                                border: isCurrent
                                    ? Border.all(color: const Color(0xFF06B6D4).withOpacity(0.35))
                                    : null,
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                leading: SizedBox(
                                  width: 28,
                                  child: Center(
                                    child: isCurrent
                                        ? AuraEqualizerBars(
                                            isPlaying: isPlaying,
                                            size: 16,
                                            color: const Color(0xFF06B6D4),
                                          )
                                        : Text(
                                            '${index + 1}',
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.4),
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                  ),
                                ),
                                title: Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isCurrent ? const Color(0xFF06B6D4) : Colors.white,
                                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  song.artistDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.55),
                                    fontSize: 11.5,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      song.durationFormatted,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.4),
                                        fontSize: 12,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.more_vert_rounded, color: Colors.white70, size: 20),
                                      tooltip: 'Options',
                                      onPressed: () => AppleTrackMenu.show(context, song),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  AudioPlayerService.instance.playSong(song, contextQueue: _songs, indexInQueue: index);
                                },
                              ),
                            );
                          },
                          childCount: _songs.length,
                        ),
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
    );
  }
}
