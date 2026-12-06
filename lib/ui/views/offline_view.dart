// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Authentic Apple Music Styled "Library" View

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../models/playlist_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/download_service.dart';
import '../../services/storage_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';
import '../widgets/aura_loader.dart';
import '../widgets/aura_toast.dart';

enum LibrarySubPage { none, downloads, liked, playlists, imported }

class OfflineView extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const OfflineView({super.key, this.onBackToHome});

  @override
  State<OfflineView> createState() => OfflineViewState();
}

class OfflineViewState extends State<OfflineView> {
  LibrarySubPage _currentSubPage = LibrarySubPage.none;
  Playlist? _selectedPlaylist;

  String? _selectedVaultAlbum;
  List<Song>? _selectedVaultAlbumSongs;

  String? _selectedVaultArtist;
  List<Song>? _selectedVaultArtistSongs;

  List<Song> _vaultSongs = [];
  List<Song> _likedSongs = [];
  List<Playlist> _playlists = [];
  List<Song> _importedSongs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    refreshAll();
  }

  /// Public method so PopScope can handle back button
  bool handleBack() {
    if (_selectedVaultAlbum != null) {
      setState(() {
        _selectedVaultAlbum = null;
        _selectedVaultAlbumSongs = null;
      });
      return true;
    }
    if (_selectedVaultArtist != null) {
      setState(() {
        _selectedVaultArtist = null;
        _selectedVaultArtistSongs = null;
      });
      return true;
    }
    if (_selectedPlaylist != null) {
      setState(() => _selectedPlaylist = null);
      return true;
    }
    if (_currentSubPage != LibrarySubPage.none) {
      setState(() => _currentSubPage = LibrarySubPage.none);
      return true;
    }
    return false;
  }

  Future<void> refreshAll() async {
    setState(() => _isLoading = true);
    final vault = await DownloadService.getVaultSongs();
    final liked = StorageService.getFavorites();
    final pl = StorageService.getPlaylists();
    final imported = StorageService.getOfflineSongs();

    if (mounted) {
      setState(() {
        _vaultSongs = vault;
        _likedSongs = liked;
        _playlists = pl;
        _importedSongs = imported;
        _isLoading = false;
      });
    }
  }

  Future<void> _importMedia() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'm4a', 'flac', 'wav', 'aac', 'ogg'],
        allowMultiple: true,
      );

      if (result != null && result.paths.isNotEmpty) {
        final current = List<Song>.from(_importedSongs);
        for (var p in result.paths.whereType<String>()) {
          if (!current.any((s) => s.localPath == p)) {
            final file = File(p);
            final fileName = file.uri.pathSegments.last;
            final parentFolder = file.parent.uri.pathSegments.where((s) => s.isNotEmpty).isNotEmpty
                ? file.parent.uri.pathSegments.where((s) => s.isNotEmpty).last
                : 'Phone Music';
            final title = fileName.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
            final ext = p.substring(p.lastIndexOf('.') + 1).toUpperCase();

            current.add(
              Song(
                id: 'local_${p.hashCode}',
                title: title,
                subtitle: 'Imported ($ext)',
                album: parentFolder,
                duration: 0,
                image: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=500&auto=format&fit=crop&q=80',
                artists: [parentFolder],
                primaryArtist: parentFolder,
                streamUrl: p,
                isLocal: true,
                localPath: p,
                format: ext,
                bitrate: 'Native',
              ),
            );
          }
        }
        StorageService.saveOfflineSongs(current);
        setState(() => _importedSongs = current);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: AuraLoader(size: 48, label: 'Scanning offline vault...'),
      );
    }

    if (_selectedVaultAlbum != null && _selectedVaultAlbumSongs != null) {
      return _buildVaultAlbumDetailPage(_selectedVaultAlbum!, _selectedVaultAlbumSongs!);
    }

    if (_selectedVaultArtist != null && _selectedVaultArtistSongs != null) {
      return _buildVaultArtistDetailPage(_selectedVaultArtist!, _selectedVaultArtistSongs!);
    }

    if (_selectedPlaylist != null) {
      return _buildPlaylistDetailPage(_selectedPlaylist!);
    }

    switch (_currentSubPage) {
      case LibrarySubPage.downloads:
        return _buildDownloadsSubPage();
      case LibrarySubPage.liked:
        return _buildLikedSubPage();
      case LibrarySubPage.playlists:
        return _buildPlaylistsSubPage();
      case LibrarySubPage.imported:
        return _buildImportedSubPage();
      case LibrarySubPage.none:
        return _buildLibraryRoot();
    }
  }

  // ---------------------------------------------------------------------------
  // 1. APPLE MUSIC LIBRARY ROOT
  // ---------------------------------------------------------------------------
  Widget _buildLibraryRoot() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Library',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5),
          ),
          const SizedBox(height: 6),
          const Text(
            'All your offline music, saved playlists, and imports',
            style: TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
          ),
          const SizedBox(height: 22),

          // Navigation Section List (Apple Music Card Style)
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF10121C).withOpacity(0.85),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Column(
              children: [
                _buildLibraryNavRow(
                  icon: Icons.arrow_circle_down_rounded,
                  iconColor: const Color(0xFF06B6D4),
                  title: 'Downloaded Music',
                  badge: '${_vaultSongs.length} songs',
                  onTap: () => setState(() => _currentSubPage = LibrarySubPage.downloads),
                  isFirst: true,
                ),
                _buildDivider(),
                _buildLibraryNavRow(
                  icon: Icons.favorite_rounded,
                  iconColor: const Color(0xFFF43F5E),
                  title: 'Liked Songs',
                  badge: '${_likedSongs.length} songs',
                  onTap: () => setState(() => _currentSubPage = LibrarySubPage.liked),
                ),
                _buildDivider(),
                _buildLibraryNavRow(
                  icon: Icons.playlist_play_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  title: 'Playlists',
                  badge: '${_playlists.length} playlists',
                  onTap: () => setState(() => _currentSubPage = LibrarySubPage.playlists),
                ),
                _buildDivider(),
                _buildLibraryNavRow(
                  icon: Icons.folder_shared_rounded,
                  iconColor: const Color(0xFF8B5CF6),
                  title: 'Imported Phone Music',
                  badge: '${_importedSongs.length} tracks',
                  onTap: () => setState(() => _currentSubPage = LibrarySubPage.imported),
                  isLast: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Quick Recent Downloads Section
          if (_vaultSongs.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recently Downloaded',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                TextButton(
                  onPressed: () => setState(() => _currentSubPage = LibrarySubPage.downloads),
                  child: const Text('See All', style: TextStyle(color: Color(0xFF06B6D4), fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _vaultSongs.take(5).length,
              itemBuilder: (ctx, idx) => _buildSimpleTrackTile(_vaultSongs[idx], _vaultSongs, idx),
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildLibraryNavRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String badge,
    required VoidCallback onTap,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(22) : Radius.zero,
        bottom: isLast ? const Radius.circular(22) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
            Text(
              badge,
              style: const TextStyle(fontSize: 12, color: Color(0xFF71717A), fontFamily: 'monospace'),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.white30),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.only(left: 70),
      child: Divider(color: Colors.white.withOpacity(0.06), height: 1),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. SUB-PAGE: DOWNLOADED MUSIC (VAULT) WITH 3 TABS (Songs, Albums, Artists)
  // ---------------------------------------------------------------------------
  Widget _buildDownloadsSubPage() {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sub-bar with back button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF06B6D4)),
                  onPressed: () => setState(() => _currentSubPage = LibrarySubPage.none),
                ),
                const SizedBox(width: 4),
                const Text(
                  'Downloaded Music',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const Spacer(),
                if (_vaultSongs.isNotEmpty)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF06B6D4),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    onPressed: () {
                      AudioPlayerService.instance.playSong(_vaultSongs.first, contextQueue: _vaultSongs, indexInQueue: 0);
                    },
                  ),
              ],
            ),
          ),

          // 3 Tabs: Songs | Albums | Artists
          TabBar(
            indicatorColor: const Color(0xFF06B6D4),
            indicatorSize: TabBarIndicatorSize.label,
            labelColor: const Color(0xFF06B6D4),
            unselectedLabelColor: Colors.white60,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: [
              Tab(text: 'Songs (${_vaultSongs.length})'),
              const Tab(text: 'Albums'),
              const Tab(text: 'Artists'),
            ],
          ),

          Expanded(
            child: _vaultSongs.isEmpty
                ? _buildEmptyState('No downloaded songs in Vault', Icons.arrow_circle_down_rounded)
                : TabBarView(
                    children: [
                      // TAB 1: Songs List
                      ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _vaultSongs.length,
                        itemBuilder: (ctx, idx) => _buildSimpleTrackTile(_vaultSongs[idx], _vaultSongs, idx),
                      ),

                      // TAB 2: Grouped by Albums
                      _buildVaultAlbumsTab(),

                      // TAB 3: Grouped by Artists
                      _buildVaultArtistsTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildVaultAlbumsTab() {
    // Group songs by album
    final Map<String, List<Song>> albumMap = {};
    for (var s in _vaultSongs) {
      final alb = s.album.isEmpty ? 'Single Tracks' : s.album;
      albumMap.putIfAbsent(alb, () => []).add(s);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: albumMap.length,
      itemBuilder: (ctx, idx) {
        final albumName = albumMap.keys.elementAt(idx);
        final albumSongs = albumMap[albumName]!;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF10121C).withOpacity(0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: ListTile(
            leading: AuraImage(
              image: albumSongs.first.image,
              width: 44,
              height: 44,
              borderRadius: BorderRadius.circular(10),
            ),
            title: Text(albumName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
            subtitle: Text('${albumSongs.length} downloaded tracks', style: const TextStyle(fontSize: 11, color: Color(0xFF71717A))),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white38, size: 22),
            onTap: () {
              setState(() {
                _selectedVaultAlbum = albumName;
                _selectedVaultAlbumSongs = albumSongs;
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildVaultArtistsTab() {
    // Group songs by artist
    final Map<String, List<Song>> artistMap = {};
    for (var s in _vaultSongs) {
      final art = s.primaryArtist.isEmpty ? 'Unknown Artist' : s.primaryArtist;
      artistMap.putIfAbsent(art, () => []).add(s);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: artistMap.length,
      itemBuilder: (ctx, idx) {
        final artistName = artistMap.keys.elementAt(idx);
        final artistSongs = artistMap[artistName]!;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF10121C).withOpacity(0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: ListTile(
            leading: AuraImage(
              image: artistSongs.first.image,
              width: 44,
              height: 44,
              borderRadius: BorderRadius.circular(22),
            ),
            title: Text(artistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
            subtitle: Text('${artistSongs.length} downloaded tracks', style: const TextStyle(fontSize: 11, color: Color(0xFF71717A))),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white38, size: 22),
            onTap: () {
              setState(() {
                _selectedVaultArtist = artistName;
                _selectedVaultArtistSongs = artistSongs;
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildVaultAlbumDetailPage(String albumTitle, List<Song> songs) {
    return Column(
      children: [
        // Top Bar with Back Arrow
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF06B6D4)),
                onPressed: () => setState(() {
                  _selectedVaultAlbum = null;
                  _selectedVaultAlbumSongs = null;
                }),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  albumTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
            ],
          ),
        ),

        // Album Hero Info
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              AuraImage(
                image: songs.first.image,
                width: 84,
                height: 84,
                borderRadius: BorderRadius.circular(16),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      albumTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      songs.first.primaryArtist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF06B6D4), fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${songs.length} Tracks • Downloaded Offline',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF71717A)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Action Buttons: Play All + Shuffle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06B6D4),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  onPressed: () {
                    AudioPlayerService.instance.playSong(songs.first, contextQueue: songs, indexInQueue: 0);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withOpacity(0.15)),
                    backgroundColor: Colors.white.withOpacity(0.06),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.shuffle_rounded, size: 20, color: Color(0xFF06B6D4)),
                  label: const Text('Shuffle', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  onPressed: () {
                    final shuffled = List<Song>.from(songs)..shuffle();
                    AudioPlayerService.instance.playSong(shuffled.first, contextQueue: shuffled, indexInQueue: 0);
                  },
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 4),

        // Track List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            itemCount: songs.length,
            itemBuilder: (ctx, idx) => _buildSimpleTrackTile(songs[idx], songs, idx),
          ),
        ),
      ],
    );
  }

  Widget _buildVaultArtistDetailPage(String artistName, List<Song> songs) {
    return Column(
      children: [
        // Top Bar with Back Arrow
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF06B6D4)),
                onPressed: () => setState(() {
                  _selectedVaultArtist = null;
                  _selectedVaultArtistSongs = null;
                }),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  artistName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
            ],
          ),
        ),

        // Artist Hero Info
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              AuraImage(
                image: songs.first.image,
                width: 84,
                height: 84,
                borderRadius: BorderRadius.circular(42),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      artistName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${songs.length} Tracks • Downloaded Offline',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF71717A)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Action Buttons: Play All + Shuffle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06B6D4),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  onPressed: () {
                    AudioPlayerService.instance.playSong(songs.first, contextQueue: songs, indexInQueue: 0);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withOpacity(0.15)),
                    backgroundColor: Colors.white.withOpacity(0.06),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.shuffle_rounded, size: 20, color: Color(0xFF06B6D4)),
                  label: const Text('Shuffle', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  onPressed: () {
                    final shuffled = List<Song>.from(songs)..shuffle();
                    AudioPlayerService.instance.playSong(shuffled.first, contextQueue: shuffled, indexInQueue: 0);
                  },
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 4),

        // Track List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            itemCount: songs.length,
            itemBuilder: (ctx, idx) => _buildSimpleTrackTile(songs[idx], songs, idx),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 3. SUB-PAGE: LIKED SONGS
  // ---------------------------------------------------------------------------
  Widget _buildLikedSubPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF43F5E)),
                onPressed: () => setState(() => _currentSubPage = LibrarySubPage.none),
              ),
              const SizedBox(width: 4),
              const Text(
                'Liked Songs',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const Spacer(),
              if (_likedSongs.isNotEmpty) ...[
                IconButton(
                  icon: const Icon(Icons.shuffle_rounded, color: Colors.white70),
                  onPressed: () {
                    final list = List<Song>.from(_likedSongs)..shuffle();
                    AudioPlayerService.instance.playSong(list.first, contextQueue: list, indexInQueue: 0);
                  },
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF43F5E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Play', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  onPressed: () {
                    AudioPlayerService.instance.playSong(_likedSongs.first, contextQueue: _likedSongs, indexInQueue: 0);
                  },
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: _likedSongs.isEmpty
              ? _buildEmptyState('No liked songs yet', Icons.favorite_border_rounded)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _likedSongs.length,
                  itemBuilder: (ctx, idx) => _buildSimpleTrackTile(
                    _likedSongs[idx],
                    _likedSongs,
                    idx,
                    dismissLabel: 'Dislike',
                    dismissIcon: Icons.favorite_border_rounded,
                    dismissColor: const Color(0xFFF43F5E),
                    onDismissed: () async {
                      await StorageService.removeFavorite(_likedSongs[idx].id);
                      AuraToast.show(
                        title: 'Removed from Liked Songs',
                        subtitle: _likedSongs[idx].title,
                        icon: Icons.favorite_border_rounded,
                        iconColor: const Color(0xFFF43F5E),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 4. SUB-PAGE: PLAYLISTS
  // ---------------------------------------------------------------------------
  Widget _buildPlaylistsSubPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF59E0B)),
                onPressed: () => setState(() => _currentSubPage = LibrarySubPage.none),
              ),
              const SizedBox(width: 4),
              const Text(
                'Playlists',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const Spacer(),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                onPressed: _showCreatePlaylistModal,
              ),
            ],
          ),
        ),
        Expanded(
          child: _playlists.isEmpty
              ? _buildEmptyState('No custom playlists created', Icons.playlist_add_rounded)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _playlists.length,
                  itemBuilder: (ctx, idx) {
                    final pl = _playlists[idx];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10121C).withOpacity(0.7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(0.06)),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFEF4444)]),
                          ),
                          child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 22),
                        ),
                        title: Text(pl.name, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 14)),
                        subtitle: Text('${pl.songs.length} tracks', style: const TextStyle(color: Color(0xFF71717A), fontSize: 11)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 19),
                              tooltip: 'Delete Playlist',
                              onPressed: () => _confirmDeletePlaylist(pl),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: Colors.white30),
                          ],
                        ),
                        onTap: () => setState(() => _selectedPlaylist = pl),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showCreatePlaylistModal() {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141724),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Create Playlist', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Color(0xFFA1A1AA)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.black),
            onPressed: () async {
              final n = nameCtrl.text.trim();
              if (n.isNotEmpty) {
                await StorageService.createPlaylist(n);
                Navigator.pop(ctx);
                refreshAll();
              }
            },
            child: const Text('Create', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _confirmDeletePlaylist(Playlist pl) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141724),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.12)),
        ),
        title: const Text('Delete Playlist?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
        content: Text(
          'Are you sure you want to delete "${pl.name}"? Tracks inside will not be deleted from your library.',
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFFA1A1AA))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              await StorageService.deletePlaylist(pl.id);
              Navigator.pop(ctx);
              if (mounted) {
                setState(() => _selectedPlaylist = null);
                refreshAll();
                AuraToast.show(
                  title: 'Playlist Deleted',
                  subtitle: pl.name,
                  icon: Icons.delete_outline_rounded,
                  iconColor: const Color(0xFFEF4444),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaylistDetailPage(Playlist pl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF59E0B)),
                onPressed: () => setState(() => _selectedPlaylist = null),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  pl.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 22),
                tooltip: 'Delete Playlist',
                onPressed: () => _confirmDeletePlaylist(pl),
              ),
              const SizedBox(width: 4),
              if (pl.songs.isNotEmpty)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  onPressed: () {
                    AudioPlayerService.instance.playSong(pl.songs.first, contextQueue: pl.songs, indexInQueue: 0);
                  },
                ),
            ],
          ),
        ),
        Expanded(
          child: pl.songs.isEmpty
              ? _buildEmptyState('This playlist is empty.\nAdd tracks via 3-dots menu.', Icons.music_off_rounded)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: pl.songs.length,
                  itemBuilder: (ctx, idx) => _buildSimpleTrackTile(
                    pl.songs[idx],
                    pl.songs,
                    idx,
                    currentPlaylistId: pl.id,
                    dismissLabel: 'Remove',
                    dismissIcon: Icons.playlist_remove_rounded,
                    dismissColor: const Color(0xFFEF4444),
                    onDismissed: () async {
                      await StorageService.removeSongFromPlaylist(pl.id, pl.songs[idx].id);
                      AuraToast.show(
                        title: 'Removed from Playlist',
                        subtitle: pl.songs[idx].title,
                        icon: Icons.playlist_remove_rounded,
                        iconColor: const Color(0xFFEF4444),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 5. SUB-PAGE: IMPORTED PHONE MUSIC (PRESERVES FOLDER HIERARCHY)
  // ---------------------------------------------------------------------------
  Widget _buildImportedSubPage() {
    // Group imported tracks by their folder
    final Map<String, List<Song>> folderMap = {};
    for (var s in _importedSongs) {
      final folder = s.album.isEmpty ? 'Standalone Files' : s.album;
      folderMap.putIfAbsent(folder, () => []).add(s);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF8B5CF6)),
                onPressed: () => setState(() => _currentSubPage = LibrarySubPage.none),
              ),
              const SizedBox(width: 4),
              const Text(
                'Imported Music',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const Spacer(),
              if (_importedSongs.isNotEmpty) ...[
                IconButton(
                  icon: const Icon(Icons.delete_sweep_rounded, color: Colors.white70, size: 20),
                  tooltip: 'Clear All Imports',
                  onPressed: _confirmClearAllImports,
                ),
                const SizedBox(width: 4),
              ],
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B5CF6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.file_upload_rounded, size: 18),
                label: const Text('Import', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                onPressed: _importMedia,
              ),
            ],
          ),
        ),
        Expanded(
          child: _importedSongs.isEmpty
              ? _buildEmptyState('No local music imported yet.\nTap "Import" to browse phone storage.', Icons.folder_open_rounded)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: folderMap.length,
                  itemBuilder: (ctx, idx) {
                    final folderName = folderMap.keys.elementAt(idx);
                    final folderSongs = folderMap[folderName]!;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10121C).withOpacity(0.75),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withOpacity(0.06)),
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: true,
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0x338B5CF6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.folder_rounded, color: Color(0xFF8B5CF6), size: 20),
                          ),
                          title: Text(
                            folderName,
                            style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 14),
                          ),
                          subtitle: Text(
                            '${folderSongs.length} local files',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF71717A)),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.folder_delete_rounded, color: Color(0xFFF43F5E), size: 20),
                                tooltip: 'Remove Folder',
                                onPressed: () => _confirmRemoveFolder(folderName, folderSongs),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54, size: 20),
                            ],
                          ),
                          children: folderSongs.map((song) {
                            return _buildSimpleTrackTile(
                              song,
                              folderSongs,
                              folderSongs.indexOf(song),
                              dismissLabel: 'Remove',
                              dismissIcon: Icons.delete_outline_rounded,
                              dismissColor: const Color(0xFFF43F5E),
                              onDismissed: () async {
                                await _removeImportedSong(song);
                              },
                              onCustomRemove: () async {
                                await _removeImportedSong(song);
                              },
                              customRemoveLabel: 'Remove from Imports',
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _removeImportedSong(Song song) async {
    final updated = _importedSongs.where((s) => s.id != song.id).toList();
    await StorageService.saveOfflineSongs(updated);
    setState(() => _importedSongs = updated);
    if (mounted) {
      AuraToast.show(
        title: 'Removed from Imports',
        subtitle: song.title,
        icon: Icons.delete_outline_rounded,
        iconColor: const Color(0xFFF43F5E),
      );
    }
  }

  Future<void> _confirmRemoveFolder(String folderName, List<Song> folderSongs) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF13141F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0x33F43F5E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.folder_delete_rounded, color: Color(0xFFF43F5E), size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Remove Folder',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Text(
          'Remove "$folderName" and its ${folderSongs.length} imported tracks from your library?\n\n(Original audio files on your phone will NOT be deleted).',
          style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF43F5E),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final folderSongIds = folderSongs.map((s) => s.id).toSet();
      final updated = _importedSongs.where((s) => !folderSongIds.contains(s.id)).toList();
      await StorageService.saveOfflineSongs(updated);
      setState(() => _importedSongs = updated);
      if (mounted) {
        AuraToast.show(
          title: 'Folder Removed',
          subtitle: '$folderName (${folderSongs.length} tracks)',
          icon: Icons.folder_delete_rounded,
          iconColor: const Color(0xFFF43F5E),
        );
      }
    }
  }

  Future<void> _confirmClearAllImports() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF13141F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0x33F43F5E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_sweep_rounded, color: Color(0xFFF43F5E), size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Clear All Imports',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Text(
          'Remove all ${_importedSongs.length} imported tracks from AuraMusic?\n\n(Original audio files on your phone will NOT be deleted).',
          style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF43F5E),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await StorageService.saveOfflineSongs([]);
      setState(() => _importedSongs = []);
      if (mounted) {
        AuraToast.show(
          title: 'All Imports Cleared',
          subtitle: 'Library reset',
          icon: Icons.delete_sweep_rounded,
          iconColor: const Color(0xFFF43F5E),
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // HELPER: STREAMLINED TRACK ROW WITH 3-DOTS MENU
  // ---------------------------------------------------------------------------
  Widget _buildSimpleTrackTile(
    Song song,
    List<Song> contextQueue,
    int index, {
    bool canDismiss = true,
    String dismissLabel = 'Delete',
    IconData dismissIcon = Icons.delete_outline_rounded,
    Color dismissColor = const Color(0xFFF43F5E),
    Future<void> Function()? onDismissed,
    String? currentPlaylistId,
    VoidCallback? onCustomRemove,
    String? customRemoveLabel,
  }) {
    return ListenableBuilder(
      listenable: AudioPlayerService.instance,
      builder: (context, _) {
        final player = AudioPlayerService.instance;
        final isCurrent = player.currentSong?.id == song.id;
        final isPlaying = isCurrent && player.isPlaying;

        final tile = Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isCurrent ? const Color(0x1F06B6D4) : Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isCurrent ? const Color(0x6606B6D4) : Colors.white.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  AuraImage(
                    image: song.image,
                    width: 42,
                    height: 42,
                    borderRadius: BorderRadius.circular(8),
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
                          isPlaying: isPlaying,
                          color: const Color(0xFF06B6D4),
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    AudioPlayerService.instance.playSong(song, contextQueue: contextQueue, indexInQueue: index);
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w700,
                          fontSize: 13.5,
                          color: isCurrent ? const Color(0xFF06B6D4) : Colors.white,
                        ),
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
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, color: Colors.white60, size: 20),
                onPressed: () {
                  AppleTrackMenu.show(
                    context,
                    song,
                    currentPlaylistId: currentPlaylistId,
                    onRemoveFromPlaylist: currentPlaylistId != null
                        ? () async {
                            await StorageService.removeSongFromPlaylist(currentPlaylistId, song.id);
                            refreshAll();
                          }
                        : null,
                    onRemoveCustom: onCustomRemove,
                    removeCustomLabel: customRemoveLabel,
                  );
                  refreshAll();
                },
              ),
            ],
          ),
        );

        if (!canDismiss) return tile;

        return Dismissible(
          key: ValueKey('track_tile_${song.id}_${index}_${currentPlaylistId ?? 'default'}'),
          direction: DismissDirection.endToStart,
          background: Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: dismissColor.withOpacity(0.85),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(dismissIcon, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(dismissLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
          ),
          onDismissed: (_) async {
            if (onDismissed != null) {
              await onDismissed();
            } else {
              await DownloadService.deleteFromVault(song.id);
            }
            refreshAll();
          },
          child: tile,
        );
      },
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: Colors.white24),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}
