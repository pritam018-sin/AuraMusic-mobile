// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Styled Unified 3-Dots Context Menu & Action Sheet

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/album_model.dart';
import '../../models/artist_model.dart';
import '../../models/playlist_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/download_service.dart';
import '../../services/storage_service.dart';
import '../widgets/aura_image.dart';
import '../widgets/aura_toast.dart';

class AppleTrackMenu {
  static void show(
    BuildContext context,
    Song song, {
    Function(Artist)? onOpenArtist,
    Function(Album)? onOpenAlbum,
    String? currentPlaylistId,
    VoidCallback? onRemoveFromPlaylist,
    VoidCallback? onRemoveCustom,
    String? removeCustomLabel,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _AppleTrackMenuSheet(
        song: song,
        onOpenArtist: onOpenArtist,
        onOpenAlbum: onOpenAlbum,
        currentPlaylistId: currentPlaylistId,
        onRemoveFromPlaylist: onRemoveFromPlaylist,
        onRemoveCustom: onRemoveCustom,
        removeCustomLabel: removeCustomLabel,
      ),
    );
  }

  static void showPlaylistPicker(BuildContext context, Song song) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _PlaylistPickerSheet(song: song),
    );
  }
}

class _AppleTrackMenuSheet extends StatefulWidget {
  final Song song;
  final Function(Artist)? onOpenArtist;
  final Function(Album)? onOpenAlbum;
  final String? currentPlaylistId;
  final VoidCallback? onRemoveFromPlaylist;
  final VoidCallback? onRemoveCustom;
  final String? removeCustomLabel;

  const _AppleTrackMenuSheet({
    required this.song,
    this.onOpenArtist,
    this.onOpenAlbum,
    this.currentPlaylistId,
    this.onRemoveFromPlaylist,
    this.onRemoveCustom,
    this.removeCustomLabel,
  });

  @override
  State<_AppleTrackMenuSheet> createState() => _AppleTrackMenuSheetState();
}

class _AppleTrackMenuSheetState extends State<_AppleTrackMenuSheet> {
  bool _isFav = false;
  bool _isInVault = false;

  @override
  void initState() {
    super.initState();
    _isFav = StorageService.isFavorite(widget.song.id);
    _checkVault();
  }

  Future<void> _checkVault() async {
    final inVault = await DownloadService.isSongInVault(widget.song.id);
    if (mounted) setState(() => _isInVault = inVault);
  }

  void _showPlaylistPicker() {
    Navigator.pop(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _PlaylistPickerSheet(song: widget.song),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.song;

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xF212131D),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.12), width: 1),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Indicator
            Center(
              child: Container(
                width: 38,
                height: 4.5,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.24),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Track Header Card
            Row(
              children: [
                AuraImage(
                  image: s.image,
                  width: 52,
                  height: 52,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${s.artistDisplay} • ${s.album}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    _isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: _isFav ? const Color(0xFFF43F5E) : Colors.white60,
                    size: 24,
                  ),
                  onPressed: () async {
                    if (_isFav) {
                      await StorageService.removeFavorite(s.id);
                      setState(() => _isFav = false);
                      AuraToast.show(
                        title: 'Removed from Liked Songs',
                        subtitle: s.title,
                        icon: Icons.favorite_border_rounded,
                        iconColor: Colors.white70,
                      );
                    } else {
                      await StorageService.saveFavorite(s);
                      setState(() => _isFav = true);
                      AuraToast.show(
                        title: 'Added to Liked Songs',
                        subtitle: s.title,
                        icon: Icons.favorite_rounded,
                        iconColor: const Color(0xFFF43F5E),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(color: Colors.white.withOpacity(0.08), height: 1),
            const SizedBox(height: 10),

            // 1. In-App Vault Download / Delete
            if (_isInVault)
              _buildActionTile(
                icon: Icons.delete_outline_rounded,
                iconColor: const Color(0xFFF43F5E),
                title: 'Delete from Offline Vault',
                subtitle: 'Free storage space on device',
                onTap: () async {
                  Navigator.pop(context);
                  final deleted = await DownloadService.deleteFromVault(s.id);
                  if (deleted) {
                    AuraToast.show(
                      title: 'Deleted from Vault',
                      subtitle: s.title,
                      icon: Icons.delete_outline_rounded,
                      iconColor: const Color(0xFFF43F5E),
                    );
                  }
                },
              )
            else
              _buildActionTile(
                icon: Icons.shield_rounded,
                iconColor: const Color(0xFF06B6D4),
                title: 'Download to Vault (Offline)',
                subtitle: 'Zero data playback inside AuraMusic',
                onTap: () async {
                  Navigator.pop(context);
                  AuraToast.show(
                    title: 'Downloading to Vault...',
                    subtitle: s.title,
                    icon: Icons.arrow_circle_down_rounded,
                    iconColor: const Color(0xFF06B6D4),
                  );
                  final file = await DownloadService.downloadToVault(s);
                  if (file != null) {
                    AuraToast.show(
                      title: 'Saved to Offline Vault',
                      subtitle: s.title,
                      icon: Icons.check_circle_rounded,
                      iconColor: const Color(0xFF10B981),
                    );
                  } else {
                    AuraToast.show(
                      title: 'Download Failed',
                      subtitle: 'Please check your connection',
                      icon: Icons.error_outline_rounded,
                      iconColor: const Color(0xFFF43F5E),
                    );
                  }
                },
              ),

            // 2. Export to Phone Storage
            _buildActionTile(
              icon: Icons.folder_shared_rounded,
              iconColor: const Color(0xFF8B5CF6),
              title: 'Export to Device Storage',
              subtitle: 'Save 320kbps MP3 into /Music/AuraMusic/',
              onTap: () async {
                Navigator.pop(context);
                AuraToast.show(
                  title: 'Exporting to Device Storage...',
                  subtitle: s.title,
                  icon: Icons.folder_shared_rounded,
                  iconColor: const Color(0xFF8B5CF6),
                );
                final file = await DownloadService.downloadToLocalStorage(s);
                if (file != null) {
                  AuraToast.show(
                    title: 'Exported to Music / AuraMusic',
                    subtitle: s.title,
                    icon: Icons.check_circle_rounded,
                    iconColor: const Color(0xFF10B981),
                  );
                } else {
                  AuraToast.show(
                    title: 'Export Failed',
                    subtitle: 'Could not write to storage',
                    icon: Icons.error_outline_rounded,
                    iconColor: const Color(0xFFF43F5E),
                  );
                }
              },
            ),

            // 3. Add to Playlist
            _buildActionTile(
              icon: Icons.playlist_add_rounded,
              iconColor: const Color(0xFFF59E0B),
              title: 'Add to Playlist',
              subtitle: 'Choose or create custom playlist',
              onTap: _showPlaylistPicker,
            ),

            // 4. Remove from Playlist (when viewing inside a playlist)
            if (widget.currentPlaylistId != null || widget.onRemoveFromPlaylist != null)
              _buildActionTile(
                icon: Icons.playlist_remove_rounded,
                iconColor: const Color(0xFFEF4444),
                title: 'Remove from Playlist',
                subtitle: 'Remove this track from the current playlist',
                onTap: () async {
                  Navigator.pop(context);
                  if (widget.onRemoveFromPlaylist != null) {
                    widget.onRemoveFromPlaylist!();
                  } else if (widget.currentPlaylistId != null) {
                    await StorageService.removeSongFromPlaylist(widget.currentPlaylistId!, s.id);
                  }
                  AuraToast.show(
                    title: 'Removed from Playlist',
                    subtitle: s.title,
                    icon: Icons.playlist_remove_rounded,
                    iconColor: const Color(0xFFEF4444),
                  );
                },
              ),

            // 4b. Custom Remove (e.g. Remove from Imports)
            if (widget.onRemoveCustom != null)
              _buildActionTile(
                icon: Icons.delete_outline_rounded,
                iconColor: const Color(0xFFEF4444),
                title: widget.removeCustomLabel ?? 'Remove',
                subtitle: 'Remove this track from your imported files',
                onTap: () {
                  Navigator.pop(context);
                  widget.onRemoveCustom!();
                },
              ),

            // 5. Add to Queue (single consolidated queue option)
            _buildActionTile(
              icon: Icons.queue_music_rounded,
              iconColor: const Color(0xFF06B6D4),
              title: 'Add to Queue',
              subtitle: 'Place track into playback queue',
              onTap: () {
                Navigator.pop(context);
                AudioPlayerService.instance.addToQueue(s);
                AuraToast.show(
                  title: 'Added to Queue',
                  subtitle: s.title,
                  icon: Icons.queue_music_rounded,
                  iconColor: const Color(0xFF06B6D4),
                );
              },
            ),

            // 6. Bedtime Sleep Timer with Gradual Volume Fade-Out
            _buildActionTile(
              icon: Icons.timer_outlined,
              iconColor: const Color(0xFF67E8F9),
              title: AudioPlayerService.instance.sleepTimerRemainingMinutes != null
                  ? 'Sleep Timer (${AudioPlayerService.instance.sleepTimerRemainingMinutes}m left)'
                  : 'Sleep Timer',
              subtitle: 'Gradually fade out audio at bedtime',
              onTap: () {
                Navigator.pop(context);
                _showSleepTimerDialog(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSleepTimerDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xF212131D),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: Colors.white.withOpacity(0.12), width: 1)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.24), borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(Icons.timer_rounded, color: Color(0xFF67E8F9), size: 22),
                  SizedBox(width: 10),
                  Text('Set Bedtime Sleep Timer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                ],
              ),
              const SizedBox(height: 16),
              ...[15, 30, 45, 60].map((mins) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.bedtime_rounded, color: Color(0xFF67E8F9), size: 20),
                    title: Text('$mins Minutes', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white38),
                    onTap: () {
                      AudioPlayerService.instance.startSleepTimer(mins);
                      Navigator.pop(ctx);
                      AuraToast.show(
                        title: 'Sleep Timer Set',
                        subtitle: 'Audio will fade out in $mins minutes',
                        icon: Icons.timer_rounded,
                        iconColor: const Color(0xFF67E8F9),
                      );
                    },
                  )),
              if (AudioPlayerService.instance.sleepTimerRemainingMinutes != null)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.timer_off_rounded, color: Color(0xFFEF4444), size: 20),
                  title: const Text('Turn Off Timer', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w700, fontSize: 14)),
                  onTap: () {
                    AudioPlayerService.instance.cancelSleepTimer();
                    Navigator.pop(ctx);
                    AuraToast.show(
                      title: 'Sleep Timer Cancelled',
                      subtitle: 'Audio will continue playing',
                      icon: Icons.timer_off_rounded,
                      iconColor: const Color(0xFFEF4444),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 21, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF71717A)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.white24),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-SHEET: SCROLLABLE PLAYLIST PICKER (HANDLES 10+ PLAYLISTS SMOOTHLY)
// ---------------------------------------------------------------------------
class _PlaylistPickerSheet extends StatefulWidget {
  final Song song;

  const _PlaylistPickerSheet({required this.song});

  @override
  State<_PlaylistPickerSheet> createState() => _PlaylistPickerSheetState();
}

class _PlaylistPickerSheetState extends State<_PlaylistPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Playlist> _playlists = [];
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _playlists = StorageService.getPlaylists();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showCreateDialog() {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141724),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('New Playlist', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Playlist Name',
            hintStyle: const TextStyle(color: Color(0xFF71717A)),
            filled: true,
            fillColor: const Color(0xFF1E2235),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFFA1A1AA))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF22D3EE),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isNotEmpty) {
                final newPl = await StorageService.createPlaylist(name);
                await StorageService.addSongToPlaylist(newPl.id, widget.song);
                if (mounted) {
                  Navigator.pop(ctx); // close dialog
                  Navigator.pop(context); // close sheet
                  AuraToast.show(
                    title: 'Created "$name"',
                    subtitle: 'Added "${widget.song.title}"',
                    icon: Icons.check_circle_rounded,
                    iconColor: const Color(0xFF10B981),
                  );
                }
              }
            },
            child: const Text('Create & Add', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filter.isEmpty
        ? _playlists
        : _playlists.where((p) => p.name.toLowerCase().contains(_filter.toLowerCase())).toList();

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.65,
        decoration: BoxDecoration(
          color: const Color(0xF212131D),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.12), width: 1),
          ),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4.5,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.24),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Add to Playlist',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                TextButton.icon(
                  onPressed: _showCreateDialog,
                  icon: const Icon(Icons.add_rounded, size: 18, color: Color(0xFF22D3EE)),
                  label: const Text('New Playlist', style: TextStyle(color: Color(0xFF22D3EE), fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Search Filter if > 4 playlists
            if (_playlists.length > 4) ...[
              Container(
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF181824),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, size: 16, color: Color(0xFF71717A)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _filter = v),
                        style: const TextStyle(fontSize: 12, color: Colors.white),
                        decoration: const InputDecoration(
                          hintText: 'Filter your playlists...',
                          hintStyle: TextStyle(fontSize: 12, color: Color(0xFF71717A)),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],

            // List of Playlists
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.folder_open_rounded, size: 40, color: Colors.white24),
                          const SizedBox(height: 8),
                          Text(
                            _playlists.isEmpty ? 'No playlists created yet' : 'No matching playlist',
                            style: const TextStyle(color: Colors.white54, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _showCreateDialog,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF22D3EE),
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Create First Playlist', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (ctx, idx) {
                        final pl = filtered[idx];
                        final hasSong = pl.songs.any((s) => s.id == widget.song.id);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10121C).withOpacity(0.7),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withOpacity(0.06)),
                          ),
                          child: ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF06B6D4).withOpacity(0.7),
                                    const Color(0xFF3B82F6).withOpacity(0.7),
                                  ],
                                ),
                              ),
                              child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 20),
                            ),
                            title: Text(
                              pl.name,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                            subtitle: Text(
                              '${pl.songs.length} tracks',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF71717A)),
                            ),
                            trailing: hasSong
                                ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20)
                                : const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF22D3EE), size: 20),
                            onTap: () async {
                              await StorageService.addSongToPlaylist(pl.id, widget.song);
                              if (mounted) {
                                Navigator.pop(context);
                                AuraToast.show(
                                  title: 'Added to "${pl.name}"',
                                  subtitle: widget.song.title,
                                  icon: Icons.playlist_add_check_rounded,
                                  iconColor: const Color(0xFFF59E0B),
                                );
                              }
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
