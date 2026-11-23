// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Styled High Performance Reorderable Up Next Queue

import 'package:flutter/material.dart';
import '../../services/audio_player_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';

class QueueDrawer extends StatelessWidget {
  final VoidCallback onClose;

  const QueueDrawer({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return AnimatedBuilder(
      animation: AudioPlayerService.instance,
      builder: (context, _) {
        final player = AudioPlayerService.instance;
        final queue = player.queue;
        final currentIndex = player.currentIndex;

        return Container(
          width: isMobile ? double.infinity : 360,
          decoration: BoxDecoration(
            color: const Color(0xFF0C0E17).withOpacity(0.97),
            border: isMobile
                ? null
                : Border(
                    left: BorderSide(
                      color: Colors.white.withOpacity(0.08),
                      width: 1,
                    ),
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with Actions
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF06B6D4).withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.queue_music_rounded, color: Color(0xFF06B6D4), size: 18),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Up Next Queue',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                        Text(
                          '${queue.length} Tracks • Drag to reorder',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF71717A), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (queue.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.shuffle_rounded, size: 20, color: Colors.white70),
                        tooltip: 'Shuffle Remaining',
                        onPressed: player.toggleShuffle,
                      ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20, color: Colors.white70),
                      onPressed: onClose,
                    ),
                  ],
                ),
              ),
              const Divider(color: Color(0x1AFFFFFF), height: 1),

              // Queue List
              Expanded(
                child: queue.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.queue_music_rounded, size: 48, color: Colors.white.withOpacity(0.2)),
                            const SizedBox(height: 12),
                            const Text(
                              'Queue is empty\nPlay any track, album or playlist',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF71717A), fontSize: 13, height: 1.4),
                            ),
                          ],
                        ),
                      )
                    : ReorderableListView.builder(
                        buildDefaultDragHandles: false,
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                        itemCount: queue.length,
                        onReorder: (oldIndex, newIndex) {
                          player.reorderQueue(oldIndex, newIndex);
                        },
                        itemBuilder: (context, index) {
                          final song = queue[index];
                          final isCurrent = index == currentIndex;

                          return Dismissible(
                            key: ValueKey('queue_item_${song.id}_$index'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF43F5E).withOpacity(0.7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 18),
                              child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 22),
                            ),
                            onDismissed: (_) {
                              player.removeFromQueue(index);
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? const Color(0xFF06B6D4).withOpacity(0.14)
                                    : Colors.white.withOpacity(0.04),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isCurrent
                                      ? const Color(0xFF06B6D4).withOpacity(0.4)
                                      : Colors.white.withOpacity(0.04),
                                ),
                              ),
                              child: ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.fromLTRB(8, 2, 4, 2),
                                leading: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    AuraImage(
                                      image: song.image,
                                      width: 42,
                                      height: 42,
                                      borderRadius: BorderRadius.circular(8),
                                      placeholder: Container(
                                        width: 42,
                                        height: 42,
                                        color: const Color(0xFF1E2235),
                                        child: const Icon(Icons.music_note, color: Colors.white24, size: 18),
                                      ),
                                    ),
                                    if (isCurrent)
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.55),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Center(
                                          child: AuraEqualizerBars(
                                            isPlaying: player.isPlaying,
                                            color: const Color(0xFF06B6D4),
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                title: Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                                    color: isCurrent ? const Color(0xFF06B6D4) : Colors.white,
                                  ),
                                ),
                                subtitle: Text(
                                  song.artistDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: Color(0xFFA1A1AA)),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Move Up Button
                                    if (index > 0)
                                      IconButton(
                                        icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 18, color: Colors.white54),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                        tooltip: 'Move Up',
                                        onPressed: () => player.moveQueueItem(index, true),
                                      ),
                                    // Move Down Button
                                    if (index < queue.length - 1)
                                      IconButton(
                                        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Colors.white54),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                        tooltip: 'Move Down',
                                        onPressed: () => player.moveQueueItem(index, false),
                                      ),
                                    // Quick Remove Button
                                    IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 16, color: Colors.white38),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                      tooltip: 'Remove',
                                      onPressed: () => player.removeFromQueue(index),
                                    ),
                                    // Reorder Drag Handle
                                    ReorderableDragStartListener(
                                      index: index,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                        child: const Icon(Icons.drag_handle_rounded, color: Colors.white54, size: 20),
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () => player.playSong(song, indexInQueue: index),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // Bottom Clear Queue Button
              if (queue.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.white.withOpacity(0.12)),
                        backgroundColor: Colors.white.withOpacity(0.04),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.delete_sweep_rounded, size: 18, color: Color(0xFFF43F5E)),
                      label: const Text(
                        'Clear Queue',
                        style: TextStyle(color: Color(0xFFF43F5E), fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      onPressed: player.clearQueue,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
