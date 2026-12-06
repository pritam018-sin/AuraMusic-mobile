// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Album Detail View

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/album_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';
import '../widgets/aura_loader.dart';

class AlbumDetailView extends StatefulWidget {
  final Album album;
  final VoidCallback onBack;

  const AlbumDetailView({super.key, required this.album, required this.onBack});

  @override
  State<AlbumDetailView> createState() => _AlbumDetailViewState();
}

class _AlbumDetailViewState extends State<AlbumDetailView> {
  Album? _fullAlbum;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAlbumDetails();
  }

  Future<void> _loadAlbumDetails() async {
    setState(() => _isLoading = true);
    final details = await SaavnService.getAlbumDetails(widget.album.id);
    if (mounted) {
      setState(() {
        _fullAlbum = details ?? widget.album;
        _isLoading = false;
      });
    }
  }

  void _playAll() {
    final songs = _fullAlbum?.songs ?? [];
    if (songs.isNotEmpty) {
      AudioPlayerService.instance.playSong(songs.first, contextQueue: songs, indexInQueue: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final album = _fullAlbum ?? widget.album;
    final songs = album.songs;

    return Scaffold(
      backgroundColor: const Color(0xFF070709),
      body: Stack(
        children: [
          // Dynamic Ambient Artwork Glow
          Positioned(
            top: -60,
            left: 0,
            right: 0,
            height: 380,
            child: Opacity(
              opacity: 0.35,
              child: AuraImage(
                image: album.image,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
              child: Container(
                color: const Color(0xFF070709).withOpacity(0.85),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top App Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                        onPressed: widget.onBack,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Album',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Scrollable Content
                Expanded(
                  child: _isLoading
                      ? const Center(child: AuraLoader(size: 52, label: 'Loading album...'))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
                          children: [
                            // Album Artwork & Meta
                            Center(
                              child: Container(
                                width: 180,
                                height: 180,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.6),
                                      blurRadius: 24,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: AuraImage(
                                  image: album.image,
                                  fit: BoxFit.cover,
                                  borderRadius: BorderRadius.circular(16),
                                  placeholder: Container(
                                    color: const Color(0xFF1E293B),
                                    child: const Icon(Icons.album_rounded, size: 64, color: Colors.white38),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Album Title & Artists
                            Center(
                              child: Text(
                                album.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Center(
                              child: Text(
                                album.artist.isNotEmpty ? album.artist : 'Various Artists',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF06B6D4),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Center(
                              child: Text(
                                '${album.year.isNotEmpty ? "${album.year} • " : ""}${songs.length} Tracks',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Play All Action Button
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: songs.isNotEmpty ? _playAll : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                    elevation: 8,
                                  ),
                                  icon: const Icon(Icons.play_arrow_rounded, size: 24),
                                  label: const Text(
                                    'Play All',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),
                            const Divider(color: Color(0x1AFFFFFF), height: 1),
                            const SizedBox(height: 12),

                            // Tracklist
                            ListenableBuilder(
                              listenable: AudioPlayerService.instance,
                              builder: (context, _) {
                                final player = AudioPlayerService.instance;
                                return Column(
                                  children: List.generate(songs.length, (index) {
                                    final song = songs[index];
                                    final isCurrent = player.currentSong?.id == song.id;
                                    final isPlaying = isCurrent && player.isPlaying;

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 4),
                                      decoration: BoxDecoration(
                                        color: isCurrent ? const Color(0xFF06B6D4).withOpacity(0.12) : Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                        border: isCurrent
                                            ? Border.all(color: const Color(0xFF06B6D4).withOpacity(0.35))
                                            : null,
                                      ),
                                      child: ListTile(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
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
                                                      fontSize: 14,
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
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        subtitle: Text(
                                          song.artistDisplay,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.5),
                                            fontSize: 12,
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
                                          AudioPlayerService.instance.playSong(song, contextQueue: songs, indexInQueue: index);
                                        },
                                      ),
                                    );
                                  }),
                                );
                              },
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
  }
}
