// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Bottom Glassmorphic Player Bar matching AuraMusic PlayerBar.jsx

import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/storage_service.dart';
import '../../services/download_service.dart';
import '../widgets/aura_image.dart';

class PlayerBottomBar extends StatefulWidget {
  final VoidCallback onOpenLyrics;
  final VoidCallback onOpenQueue;
  final VoidCallback onOpenFullscreen;

  const PlayerBottomBar({
    super.key,
    required this.onOpenLyrics,
    required this.onOpenQueue,
    required this.onOpenFullscreen,
  });

  @override
  State<PlayerBottomBar> createState() => _PlayerBottomBarState();
}

class _PlayerBottomBarState extends State<PlayerBottomBar> {
  bool _isMuted = false;
  double _lastVolume = 1.0;

  void _toggleMute() {
    final player = AudioPlayerService.instance;
    if (_isMuted) {
      player.setVolume(_lastVolume > 0 ? _lastVolume : 1.0);
      setState(() => _isMuted = false);
    } else {
      _lastVolume = player.volume;
      player.setVolume(0.0);
      setState(() => _isMuted = true);
    }
  }

  void _showAddToPlaylistDialog(Song song) {
    final playlists = StorageService.getPlaylists();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF141724),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.white.withOpacity(0.12))),
          title: const Text('Add Track to Playlist', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          content: SizedBox(
            width: 320,
            child: playlists.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text('No custom playlists found in Library. Create one first in Library tab.', style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 12)),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (_, i) {
                      final pl = playlists[i];
                      final isAlreadyIn = pl.songs.any((s) => s.id == song.id);
                      return ListTile(
                        leading: const Icon(Icons.queue_music_rounded, color: Color(0xFF818CF8)),
                        title: Text(pl.name, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                        subtitle: Text('${pl.songs.length} tracks', style: const TextStyle(color: Color(0xFF71717A), fontSize: 11)),
                        trailing: isAlreadyIn
                            ? const Text('Added', style: TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.w700))
                            : const Icon(Icons.add_rounded, color: Colors.white70, size: 20),
                        onTap: () async {
                          if (!isAlreadyIn) {
                            await StorageService.addSongToPlaylist(pl.id, song);
                          }
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Added to "${pl.name}"'), backgroundColor: const Color(0xFF10B981)),
                          );
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close', style: TextStyle(color: Color(0xFFA1A1AA))),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AudioPlayerService.instance,
      builder: (context, _) {
        final player = AudioPlayerService.instance;
        final currentSong = player.currentSong;

        if (currentSong == null) {
          return const SizedBox.shrink();
        }

        return Container(
          height: 90,
          decoration: BoxDecoration(
            color: const Color(0xFF0C0E17).withOpacity(0.94),
            border: Border(
              top: BorderSide(
                color: Colors.white.withOpacity(0.08),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              // ---------------------------------------------------------- //
              // LEFT: TRACK ARTWORK & METADATA
              // ---------------------------------------------------------- //
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    // Album artwork (clickable to expand fullscreen)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: widget.onOpenFullscreen,
                        child: Stack(
                          children: [
                            AuraImage(
                              image: currentSong.image,
                              width: 54,
                              height: 54,
                              borderRadius: BorderRadius.circular(14),
                              placeholder: Container(
                                width: 54,
                                height: 54,
                                color: const Color(0xFF1E2235),
                                child: const Icon(Icons.music_note_rounded, color: Color(0xFF22D3EE)),
                              ),
                            ),
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: Colors.black.withOpacity(0.25),
                                ),
                                child: const Center(
                                  child: Icon(Icons.fullscreen_rounded, color: Colors.white70, size: 20),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Title, Artist, Badges
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  currentSong.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (currentSong.isLiveRadio)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF4444),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('LIVE FM', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white)),
                                )
                              else if (currentSong.isLocal)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('LOCAL', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white70)),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: const Color(0x33F43F5E),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0x66F43F5E)),
                                  ),
                                  child: const Text('320K', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Color(0xFFF43F5E))),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentSong.artistDisplay,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFFA1A1AA),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Heart Favorite Button
                    IconButton(
                      icon: Icon(
                        currentSong.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: currentSong.isFavorite ? const Color(0xFFF43F5E) : const Color(0xFF71717A),
                        size: 20,
                      ),
                      onPressed: () => player.toggleFavoriteCurrent(),
                      tooltip: 'Save to Favorites',
                    ),

                    // 3-Dots More Options Menu
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_horiz_rounded, size: 20, color: Color(0xFF71717A)),
                      color: const Color(0xFF141724),
                      onSelected: (val) async {
                        if (val == 'playlist') {
                          _showAddToPlaylistDialog(currentSong);
                        } else if (val == 'download') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Downloading Lossless 320k to Downloads/AuraMusic...'),
                              backgroundColor: Color(0xFF0284C7),
                              duration: Duration(seconds: 2),
                            ),
                          );
                          final saved = await DownloadService.downloadSong(currentSong);
                          if (context.mounted) {
                            if (saved != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Saved: ${saved.path.split(Platform.pathSeparator).last}'),
                                  backgroundColor: const Color(0xFF10B981),
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Download failed or not supported for this source'),
                                  backgroundColor: Color(0xFFEF4444),
                                ),
                              );
                            }
                          }
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'playlist',
                          child: Row(
                            children: [
                              Icon(Icons.playlist_add_rounded, color: Color(0xFF818CF8), size: 18),
                              SizedBox(width: 8),
                              Text('Add to Playlist...', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                        if (!currentSong.isLiveRadio && !currentSong.isLocal)
                          const PopupMenuItem(
                            value: 'download',
                            child: Row(
                              children: [
                                Icon(Icons.download_rounded, color: Color(0xFF10B981), size: 18),
                                SizedBox(width: 8),
                                Text('Save 320k Audio', style: TextStyle(color: Colors.white, fontSize: 12)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // ---------------------------------------------------------- //
              // CENTER: CONTROLS & APPLE-STYLE SCRUBBER
              // ---------------------------------------------------------- //
              Expanded(
                flex: 5,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Playback Buttons Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Infinite Mode / Auto-Refill
                        IconButton(
                          icon: Icon(
                            Icons.auto_awesome_rounded,
                            size: 17,
                            color: player.isShuffle ? const Color(0xFF22D3EE) : const Color(0xFF71717A),
                          ),
                          onPressed: player.toggleShuffle,
                          tooltip: 'Infinite Shuffle & Recommendations',
                        ),
                        const SizedBox(width: 4),

                        // Skip -10s
                        IconButton(
                          icon: const Icon(Icons.replay_10_rounded, size: 20, color: Colors.white70),
                          onPressed: () {
                            final current = player.position.inSeconds;
                            player.seek(Duration(seconds: (current - 10).clamp(0, player.duration.inSeconds)));
                          },
                          tooltip: 'Rewind 10s',
                        ),

                        // Previous
                        IconButton(
                          icon: const Icon(Icons.skip_previous_rounded, size: 24, color: Colors.white),
                          onPressed: player.previous,
                          tooltip: 'Previous Track',
                        ),
                        const SizedBox(width: 8),

                        // Play / Pause Circle
                        GestureDetector(
                          onTap: player.togglePlayPause,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: player.isBuffering
                                ? const Center(
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                                    ),
                                  )
                                : Icon(
                                    player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                    color: Colors.black,
                                    size: 22,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Next
                        IconButton(
                          icon: const Icon(Icons.skip_next_rounded, size: 24, color: Colors.white),
                          onPressed: player.next,
                          tooltip: 'Next Track',
                        ),

                        // Skip +10s
                        IconButton(
                          icon: const Icon(Icons.forward_10_rounded, size: 20, color: Colors.white70),
                          onPressed: () {
                            final current = player.position.inSeconds;
                            player.seek(Duration(seconds: (current + 10).clamp(0, player.duration.inSeconds)));
                          },
                          tooltip: 'Forward 10s',
                        ),
                        const SizedBox(width: 4),

                        // Repeat Mode
                        IconButton(
                          icon: Icon(
                            player.loopMode == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                            size: 18,
                            color: player.loopMode != LoopMode.off ? const Color(0xFF22D3EE) : const Color(0xFF71717A),
                          ),
                          onPressed: player.cycleLoopMode,
                          tooltip: 'Repeat Mode',
                        ),
                      ],
                    ),

                    // Scrubber Bar
                    Row(
                      children: [
                        Text(
                          player.positionFormatted,
                          style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace', color: Color(0xFFA1A1AA)),
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderThemeData(
                              trackHeight: 3.5,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
                              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                              activeTrackColor: const Color(0xFF22D3EE),
                              inactiveTrackColor: Colors.white.withOpacity(0.12),
                              thumbColor: Colors.white,
                              overlayColor: const Color(0xFF22D3EE).withOpacity(0.2),
                            ),
                            child: Slider(
                              value: (player.duration.inMilliseconds > 0)
                                  ? (player.position.inMilliseconds / player.duration.inMilliseconds).clamp(0.0, 1.0)
                                  : 0.0,
                              onChanged: (val) {
                                final target = player.duration * val;
                                player.seek(target);
                              },
                            ),
                          ),
                        ),
                        Text(
                          player.durationFormatted,
                          style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace', color: Color(0xFFA1A1AA)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ---------------------------------------------------------- //
              // RIGHT: LYRICS, QUEUE, VOLUME & FULLSCREEN
              // ---------------------------------------------------------- //
              Expanded(
                flex: 3,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Lyrics button
                    IconButton(
                      icon: const Icon(Icons.description_rounded, size: 19, color: Colors.white70),
                      onPressed: widget.onOpenLyrics,
                      tooltip: 'Synced Lyrics (Karaoke)',
                    ),

                    // Queue drawer button
                    IconButton(
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.queue_music_rounded, size: 21, color: Colors.white70),
                          if (player.queue.isNotEmpty)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF22D3EE)),
                                child: Text(
                                  '${player.queue.length}',
                                  style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Colors.black, fontFamily: 'monospace'),
                                ),
                              ),
                            ),
                        ],
                      ),
                      onPressed: widget.onOpenQueue,
                      tooltip: 'Up Next Queue',
                    ),

                    // Volume Icon & Slider
                    IconButton(
                      icon: Icon(
                        _isMuted || player.volume == 0
                            ? Icons.volume_off_rounded
                            : (player.volume < 0.5 ? Icons.volume_down_rounded : Icons.volume_up_rounded),
                        size: 20,
                        color: Colors.white70,
                      ),
                      onPressed: _toggleMute,
                      tooltip: _isMuted ? 'Unmute' : 'Mute',
                    ),

                    SizedBox(
                      width: 90,
                      child: SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4.5),
                          overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                          activeTrackColor: Colors.white,
                          inactiveTrackColor: Colors.white.withOpacity(0.12),
                          thumbColor: Colors.white,
                        ),
                        child: Slider(
                          value: player.volume.clamp(0.0, 1.0),
                          onChanged: (val) {
                            if (_isMuted && val > 0) setState(() => _isMuted = false);
                            player.setVolume(val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Fullscreen Expand button
                    IconButton(
                      icon: const Icon(Icons.fullscreen_rounded, size: 24, color: Colors.white),
                      onPressed: widget.onOpenFullscreen,
                      tooltip: 'Fullscreen Immersive Player',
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
}
