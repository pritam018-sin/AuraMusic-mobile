// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Library & Favorites View matching AuraMusic TabFavorites.jsx

import 'package:flutter/material.dart';
import '../../models/playlist_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/storage_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_image.dart';

class FavoritesView extends StatefulWidget {
  const FavoritesView({super.key});

  @override
  State<FavoritesView> createState() => _FavoritesViewState();
}

class _FavoritesViewState extends State<FavoritesView> {
  String _activeSubTab = 'liked'; // 'liked' | 'playlists'
  Playlist? _selectedPlaylist;

  List<Song> _favorites = [];
  List<Playlist> _playlists = [];

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _favorites = StorageService.getFavorites();
      _playlists = StorageService.getPlaylists();
      if (_selectedPlaylist != null) {
        _selectedPlaylist = _playlists.firstWhere(
          (p) => p.id == _selectedPlaylist!.id,
          orElse: () => _selectedPlaylist!,
        );
      }
    });
  }

  void _playAllLiked({bool shuffle = false}) {
    if (_favorites.isEmpty) return;
    final list = List<Song>.from(_favorites);
    if (shuffle) list.shuffle();
    AudioPlayerService.instance.playSong(list.first, contextQueue: list, indexInQueue: 0);
  }

  void _playPlaylist(Playlist pl, {bool shuffle = false}) {
    if (pl.songs.isEmpty) return;
    final list = List<Song>.from(pl.songs);
    if (shuffle) list.shuffle();
    AudioPlayerService.instance.playSong(list.first, contextQueue: list, indexInQueue: 0);
  }

  void _showCreatePlaylistDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF141724),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.white.withOpacity(0.12))),
          title: const Text('Create New Playlist', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Playlist Name',
                  labelStyle: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 12),
                  filled: true,
                  fillColor: const Color(0xFF1E2235),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Description (optional)',
                  labelStyle: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 12),
                  filled: true,
                  fillColor: const Color(0xFF1E2235),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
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
                final name = titleController.text.trim();
                if (name.isNotEmpty) {
                  final newPl = await StorageService.createPlaylist(name, descController.text.trim());
                  if (mounted) {
                    Navigator.pop(ctx);
                    _refreshData();
                    setState(() => _selectedPlaylist = newPl);
                  }
                }
              },
              child: const Text('Create', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 36,
        vertical: isMobile ? 16 : 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          if (isMobile) ...[
            Row(
              children: [
                const Text(
                  'Your Library',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0x33F43F5E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x66F43F5E)),
                  ),
                  child: const Text(
                    'PERSONAL',
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Color(0xFFF43F5E), letterSpacing: 0.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF141724),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.10)),
              ),
              child: Row(
                children: [
                  Expanded(child: _subTabButton('Liked Songs (❤️)', 'liked')),
                  const SizedBox(width: 4),
                  Expanded(child: _subTabButton('Playlists (📁)', 'playlists')),
                ],
              ),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Your Music Library',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0x33F43F5E),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0x66F43F5E)),
                          ),
                          child: const Text(
                            'PERSONAL',
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Color(0xFFF43F5E), letterSpacing: 0.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Saved tracks, custom playlists, and offline collections',
                      style: TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
                    ),
                  ],
                ),

                // View Switcher: Liked Songs vs Custom Playlists
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF141724),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.10)),
                  ),
                  child: Row(
                    children: [
                      _subTabButton('Liked Songs (❤️)', 'liked'),
                      const SizedBox(width: 4),
                      _subTabButton('Custom Playlists (📁)', 'playlists'),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),

          // -------------------------------------------------------------- //
          // SUB-TAB 1: LIKED SONGS
          // -------------------------------------------------------------- //
          if (_activeSubTab == 'liked') ...[
            Container(
              padding: EdgeInsets.all(isMobile ? 16 : 22),
              decoration: BoxDecoration(
                color: const Color(0xFF10121C).withOpacity(0.85),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withOpacity(0.10)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: isMobile ? 44 : 56,
                        height: isMobile ? 44 : 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [Color(0xFFF43F5E), Color(0xFFEC4899)]),
                          boxShadow: [
                            BoxShadow(color: const Color(0xFFF43F5E).withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: Icon(Icons.favorite_rounded, color: Colors.white, size: isMobile ? 22 : 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Liked Tracks', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                            const SizedBox(height: 2),
                            Text(
                              '${_favorites.length} saved songs • 320kbps',
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFFA1A1AA)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_favorites.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _playAllLiked(shuffle: false),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 20),
                            label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _playAllLiked(shuffle: true),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(color: Colors.white.withOpacity(0.2)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.shuffle_rounded, size: 18, color: Color(0xFF22D3EE)),
                            label: const Text('Shuffle', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),

            if (_favorites.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      const Icon(Icons.favorite_border_rounded, size: 48, color: Colors.white24),
                      const SizedBox(height: 12),
                      const Text('Your favorites list is empty', style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 4),
                      const Text('Tap the heart icon on any song to save it here', style: TextStyle(fontSize: 12, color: Color(0xFF71717A))),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _favorites.length,
                itemBuilder: (context, idx) {
                  final song = _favorites[idx];
                  final isCurrent = AudioPlayerService.instance.currentSong?.id == song.id;

                  return _LikedSongRow(
                    song: song,
                    index: idx + 1,
                    isCurrent: isCurrent,
                    onPlay: () => AudioPlayerService.instance.playSong(song, contextQueue: _favorites, indexInQueue: idx),
                    onRemove: () async {
                      await StorageService.removeFavorite(song.id);
                      _refreshData();
                    },
                  );
                },
              ),
          ]

          // -------------------------------------------------------------- //
          // SUB-TAB 2: CUSTOM PLAYLISTS
          // -------------------------------------------------------------- //
          else if (_selectedPlaylist == null) ...[
            // Playlists Grid View
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Playlists (${_playlists.length})',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                ElevatedButton.icon(
                  onPressed: _showCreatePlaylistDialog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22D3EE),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Create Playlist', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_playlists.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      const Icon(Icons.queue_music_rounded, size: 48, color: Colors.white24),
                      const SizedBox(height: 12),
                      const Text('No custom playlists yet', style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _showCreatePlaylistDialog,
                        child: const Text('+ Create First Playlist'),
                      ),
                    ],
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _playlists.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  mainAxisExtent: 140,
                ),
                itemBuilder: (context, idx) {
                  final pl = _playlists[idx];
                  return _PlaylistCard(
                    playlist: pl,
                    onTap: () => setState(() => _selectedPlaylist = pl),
                    onPlay: () => _playPlaylist(pl),
                    onDelete: () async {
                      await StorageService.deletePlaylist(pl.id);
                      _refreshData();
                    },
                  );
                },
              ),
          ] else ...[
            // Single Playlist Detail View
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _selectedPlaylist = null),
                  icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF22D3EE)),
                  tooltip: 'Back to Playlists',
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedPlaylist!.name,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      if (_selectedPlaylist!.description.isNotEmpty)
                        Text(
                          _selectedPlaylist!.description,
                          style: const TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
                        ),
                      Text(
                        '${_selectedPlaylist!.songs.length} tracks',
                        style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF71717A)),
                      ),
                    ],
                  ),
                ),
                if (_selectedPlaylist!.songs.isNotEmpty)
                  ElevatedButton.icon(
                    onPressed: () => _playPlaylist(_selectedPlaylist!),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF22D3EE),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text('Play Playlist', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            if (_selectedPlaylist!.songs.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      const Icon(Icons.music_off_rounded, size: 48, color: Colors.white24),
                      const SizedBox(height: 12),
                      const Text('This playlist is empty', style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 4),
                      const Text('Add songs to this playlist from search, charts, or player menu', style: TextStyle(fontSize: 12, color: Color(0xFF71717A))),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _selectedPlaylist!.songs.length,
                itemBuilder: (context, idx) {
                  final song = _selectedPlaylist!.songs[idx];
                  return _PlaylistSongRow(
                    song: song,
                    index: idx + 1,
                    onPlay: () => AudioPlayerService.instance.playSong(song, contextQueue: _selectedPlaylist!.songs, indexInQueue: idx),
                    onRemove: () async {
                      await StorageService.removeSongFromPlaylist(_selectedPlaylist!.id, song.id);
                      _refreshData();
                    },
                  );
                },
              ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _subTabButton(String label, String tabId) {
    final isChosen = _activeSubTab == tabId && _selectedPlaylist == null;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeSubTab = tabId;
          _selectedPlaylist = null;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isChosen ? const Color(0xFFF43F5E) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isChosen ? FontWeight.w800 : FontWeight.w600,
            color: isChosen ? Colors.white : const Color(0xFFA1A1AA),
          ),
        ),
      ),
    );
  }
}

class _LikedSongRow extends StatefulWidget {
  final Song song;
  final int index;
  final bool isCurrent;
  final VoidCallback onPlay;
  final VoidCallback onRemove;

  const _LikedSongRow({
    required this.song,
    required this.index,
    required this.isCurrent,
    required this.onPlay,
    required this.onRemove,
  });

  @override
  State<_LikedSongRow> createState() => _LikedSongRowState();
}

class _LikedSongRowState extends State<_LikedSongRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color bg = const Color(0xFF10121C).withOpacity(0.65);
    Color borderColor = Colors.white.withOpacity(0.06);

    if (widget.isCurrent) {
      bg = const Color(0xFFF43F5E).withOpacity(0.12);
      borderColor = const Color(0xFFF43F5E).withOpacity(0.45);
    } else if (_isHovered) {
      bg = Colors.white.withOpacity(0.07);
      borderColor = Colors.white.withOpacity(0.15);
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '${widget.index}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFF71717A)),
              ),
            ),
            const SizedBox(width: 10),

            AuraImage(
              image: widget.song.image,
              width: 44,
              height: 44,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(width: 14),

            Expanded(
              child: GestureDetector(
                onTap: widget.onPlay,
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: widget.isCurrent
                            ? const Color(0xFFF43F5E)
                            : (_isHovered ? const Color(0xFFFDA4AF) : Colors.white),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.song.artistDisplay} • ${widget.song.album}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Color(0xFFA1A1AA)),
                    ),
                  ],
                ),
              ),
            ),

            Text(
              widget.song.durationFormatted,
              style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFFA1A1AA)),
            ),
            const SizedBox(width: 4),

            IconButton(
              icon: const Icon(Icons.more_vert_rounded, size: 20, color: Color(0xFFA1A1AA)),
              tooltip: 'Options',
              onPressed: () => AppleTrackMenu.show(context, widget.song),
            ),

            IconButton(
              onPressed: widget.onRemove,
              icon: const Icon(Icons.favorite_rounded, size: 20, color: Color(0xFFF43F5E)),
              tooltip: 'Remove from Liked Songs',
            ),

            IconButton(
              onPressed: widget.onPlay,
              icon: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.isCurrent ? const Color(0xFFF43F5E) : Colors.white.withOpacity(0.12),
                ),
                child: Icon(
                  widget.isCurrent ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              tooltip: 'Play track',
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistCard extends StatefulWidget {
  final Playlist playlist;
  final VoidCallback onTap;
  final VoidCallback onPlay;
  final VoidCallback onDelete;

  const _PlaylistCard({
    required this.playlist,
    required this.onTap,
    required this.onPlay,
    required this.onDelete,
  });

  @override
  State<_PlaylistCard> createState() => _PlaylistCardState();
}

class _PlaylistCardState extends State<_PlaylistCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final pl = widget.playlist;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _isHovered ? Colors.white.withOpacity(0.08) : const Color(0xFF10121C).withOpacity(0.70),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _isHovered ? Colors.white.withOpacity(0.20) : Colors.white.withOpacity(0.08),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4F46E5).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.queue_music_rounded, color: Color(0xFF818CF8), size: 20),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 18, color: Color(0xFFA1A1AA)),
                    color: const Color(0xFF181824),
                    onSelected: (val) {
                      if (val == 'delete') widget.onDelete();
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 16),
                            SizedBox(width: 8),
                            Text('Delete Playlist', style: TextStyle(color: Color(0xFFEF4444), fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pl.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${pl.songs.length} tracks',
                    style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace', color: Color(0xFF71717A)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaylistSongRow extends StatelessWidget {
  final Song song;
  final int index;
  final VoidCallback onPlay;
  final VoidCallback onRemove;

  const _PlaylistSongRow({
    required this.song,
    required this.index,
    required this.onPlay,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF10121C).withOpacity(0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06), width: 1),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$index',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFF71717A)),
            ),
          ),
          const SizedBox(width: 10),

          AuraImage(
            image: song.image,
            width: 42,
            height: 42,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: GestureDetector(
              onTap: onPlay,
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artistDisplay,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFFA1A1AA)),
                  ),
                ],
              ),
            ),
          ),

          Text(
            song.durationFormatted,
            style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFFA1A1AA)),
          ),
          const SizedBox(width: 4),

          IconButton(
            icon: const Icon(Icons.more_vert_rounded, size: 20, color: Color(0xFFA1A1AA)),
            tooltip: 'Options',
            onPressed: () => AppleTrackMenu.show(context, song, onRemoveFromPlaylist: onRemove),
          ),

          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFFA1A1AA)),
            tooltip: 'Remove from playlist',
          ),

          IconButton(
            onPressed: onPlay,
            icon: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.12),
              ),
              child: const Icon(Icons.play_arrow_rounded, size: 18, color: Colors.white),
            ),
            tooltip: 'Play track',
          ),
        ],
      ),
    );
  }
}
