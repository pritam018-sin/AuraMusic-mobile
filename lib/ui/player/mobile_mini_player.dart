// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Styled Floating Mini-Player Pill for Mobile

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../services/audio_player_service.dart';
import '../widgets/aura_image.dart';
import 'apple_track_menu.dart';

class MobileMiniPlayer extends StatelessWidget {
  final VoidCallback onExpand;

  const MobileMiniPlayer({super.key, required this.onExpand});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AudioPlayerService.instance,
      builder: (context, _) {
        final player = AudioPlayerService.instance;
        final song = player.currentSong;

        if (song == null) return const SizedBox.shrink();

        final progress = (player.duration.inSeconds > 0)
            ? (player.position.inSeconds / player.duration.inSeconds).clamp(0.0, 1.0)
            : 0.0;

        return Dismissible(
          key: ValueKey('mini_player_${song.id}'),
          direction: DismissDirection.horizontal,
          onDismissed: (_) {
            AudioPlayerService.instance.stop();
          },
          background: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF43F5E).withOpacity(0.25),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 20),
            child: const Icon(Icons.close_rounded, color: Color(0xFFF43F5E), size: 24),
          ),
          secondaryBackground: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF43F5E).withOpacity(0.25),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.close_rounded, color: Color(0xFFF43F5E), size: 24),
          ),
          child: GestureDetector(
            onTap: onExpand,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.45),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    color: const Color(0xEB161826),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.12), width: 0.8),
                  ),
                  child: Stack(
                    children: [
                      // Main Content Row
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          children: [
                            // Album Thumbnail
                            AuraImage(
                              image: song.image,
                              width: 44,
                              height: 44,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            const SizedBox(width: 12),

                            // Song Title & Artist
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    song.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    song.artistDisplay,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.white.withOpacity(0.6),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Apple Track Options Menu
                            IconButton(
                              icon: const Icon(Icons.more_horiz_rounded, color: Colors.white70, size: 22),
                              tooltip: 'Options',
                              onPressed: () => AppleTrackMenu.show(context, song),
                            ),

                            // Play / Pause Button
                            IconButton(
                              icon: player.isBuffering
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : Icon(
                                      player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                              onPressed: player.togglePlayPause,
                            ),

                            // Skip Next Button
                            IconButton(
                              icon: const Icon(Icons.skip_next_rounded, color: Colors.white70, size: 24),
                              onPressed: player.next,
                            ),

                            // Close / Stop Button
                            IconButton(
                              icon: const Icon(Icons.close_rounded, color: Colors.white38, size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                              onPressed: player.stop,
                            ),
                          ],
                        ),
                      ),

                      // Bottom Progress Line
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: progress,
                          child: Container(
                            height: 2,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFF06B6D4), Color(0xFFF43F5E)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  }
}
