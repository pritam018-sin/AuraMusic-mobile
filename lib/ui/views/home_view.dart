// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Home View matching AuraMusic TabHome.jsx

import 'package:flutter/material.dart';
import '../../models/album_model.dart';
import '../../models/artist_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/connectivity_service.dart';
import '../../services/download_service.dart';
import '../../services/saavn_service.dart';
import '../../services/storage_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';

class HomeView extends StatefulWidget {
  final ValueChanged<String>? onSearchArtist;
  final ValueChanged<Artist>? onOpenArtist;
  final Function(Album)? onOpenAlbum;
  final ValueChanged<CuratedPlaylistInfo>? onOpenPlaylist;
  final VoidCallback? onOpenAllArtists;
  final VoidCallback? onOpenLibrary;

  const HomeView({
    super.key,
    this.onSearchArtist,
    this.onOpenArtist,
    this.onOpenAlbum,
    this.onOpenPlaylist,
    this.onOpenAllArtists,
    this.onOpenLibrary,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  HomeFeedData? _feed;
  List<Song> _vaultSongs = [];
  bool _isLoading = true;
  bool _isOfflineMode = false;
  String? _loadingPlaylistId;
  String? _justAddedId;
  int _recentSubTab = 0; // 0 = Songs, 1 = Albums

  @override
  void initState() {
    super.initState();
    ConnectivityService.isOfflineNotifier.addListener(_onConnectivityChanged);
    _loadFeed();
  }

  @override
  void dispose() {
    ConnectivityService.isOfflineNotifier.removeListener(_onConnectivityChanged);
    super.dispose();
  }

  void _onConnectivityChanged() {
    if (mounted) {
      if (!ConnectivityService.isOffline && _isOfflineMode) {
        _loadFeed();
      } else if (ConnectivityService.isOffline && !_isOfflineMode) {
        setState(() => _isOfflineMode = true);
      }
    }
  }

  Future<void> _loadFeed() async {
    setState(() => _isLoading = true);

    // 1. Always load local vault songs first (instant offline availability)
    try {
      _vaultSongs = await DownloadService.getVaultSongs();
    } catch (_) {
      _vaultSongs = [];
    }

    // 2. Check connection
    final isConnected = await ConnectivityService.checkConnection();
    _isOfflineMode = !isConnected;

    HomeFeedData? data;
    if (isConnected) {
      try {
        data = await SaavnService.getHomeFeed();
      } catch (_) {
        _isOfflineMode = true;
      }
    }

    if (mounted) {
      setState(() {
        _feed = data;
        _isLoading = false;
      });
    }
  }

  Future<void> _playCuratedPlaylist(CuratedPlaylistInfo pl) async {
    setState(() => _loadingPlaylistId = pl.id);
    List<Song> songs = [];
    if (int.tryParse(pl.id) != null) {
      songs = await SaavnService.getPlaylistSongs(pl.id);
    }
    if (songs.isEmpty) {
      songs = await SaavnService.search(pl.query, limit: 35);
    }
    if (mounted) setState(() => _loadingPlaylistId = null);
    if (songs.isNotEmpty) {
      AudioPlayerService.instance.playSong(songs.first, contextQueue: songs, indexInQueue: 0);
    }
  }

  void _handleAddToQueue(Song song) {
    AudioPlayerService.instance.addToQueue(song);
    setState(() => _justAddedId = song.id);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _justAddedId = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 38,
              height: 38,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF22D3EE)),
            ),
            SizedBox(height: 16),
            Text(
              'Curating your personalized lossless feed...',
              style: TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFFA1A1AA)),
            ),
          ],
        ),
      );
    }

    final hero = _feed?.hero ?? (_vaultSongs.isNotEmpty ? _vaultSongs.first : null);
    final topArtists = _feed?.topArtists ?? [];
    final curatedPlaylists = _feed?.curatedPlaylists ?? [];
    final charts = _feed?.trendingCharts ?? [];

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 650;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: isMobile ? 14 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // -------------------------------------------------------------- //
          // 0. OFFLINE STATUS NOTIFICATION CAPSULE
          // -------------------------------------------------------------- //
          if (_isOfflineMode) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF06B6D4).withOpacity(0.18),
                    const Color(0xFFA855F7).withOpacity(0.12),
                  ],
                ),
                border: Border.all(color: const Color(0xFF06B6D4).withOpacity(0.35)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF06B6D4).withOpacity(0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06B6D4).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.cloud_off_rounded, color: Color(0xFF22D3EE), size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'OFFLINE MODE ACTIVE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: Color(0xFF22D3EE),
                          ),
                        ),
                        Text(
                          _vaultSongs.isNotEmpty
                              ? 'Showing ${_vaultSongs.length} songs from your Downloaded Vault'
                              : 'No offline songs downloaded. Connect to stream.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _loadFeed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.12),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: const Text('Retry', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],

          // -------------------------------------------------------------- //
          // 1. HERO FEATURED SPOTLIGHT CARD
          // -------------------------------------------------------------- //
          if (hero != null) ...[
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white.withOpacity(0.12), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  // Blurred Backdrop
                  Positioned.fill(
                    child: AuraImage(
                      image: hero.image,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF070709).withOpacity(0.96),
                            const Color(0xFF070709).withOpacity(0.85),
                            const Color(0xFF070709).withOpacity(0.40),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                    ),
                  ),

                  // Hero Content
                  Padding(
                    padding: EdgeInsets.all(isMobile ? 18 : 32),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left: Meta and Play Button
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _isOfflineMode ? const Color(0x3322D3EE) : const Color(0x33F43F5E),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _isOfflineMode ? const Color(0x6622D3EE) : const Color(0x66F43F5E),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _isOfflineMode ? Icons.offline_bolt_rounded : Icons.local_fire_department_rounded,
                                      size: 14,
                                      color: _isOfflineMode ? const Color(0xFF22D3EE) : const Color(0xFFF43F5E),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _isOfflineMode ? 'Lossless Vault • Offline Ready' : '#1 Trending • 320k Lossless',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: _isOfflineMode ? const Color(0xFF22D3EE) : const Color(0xFFF43F5E),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                hero.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isMobile ? 24 : 34,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${hero.artistDisplay} • ${hero.album}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFFD4D4D8),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: () => AudioPlayerService.instance.playSong(
                                      hero,
                                      contextQueue: _isOfflineMode ? _vaultSongs : [hero],
                                      indexInQueue: _isOfflineMode ? _vaultSongs.indexOf(hero) : 0,
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _isOfflineMode ? const Color(0xFF22D3EE) : Colors.white,
                                      foregroundColor: Colors.black,
                                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                      elevation: 8,
                                    ),
                                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                    label: Text(
                                      _isOfflineMode ? 'Play Offline' : 'Play Featured',
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  IconButton(
                                    onPressed: () => AppleTrackMenu.show(context, hero),
                                    icon: const Icon(Icons.more_horiz_rounded, color: Colors.white70, size: 28),
                                    tooltip: 'More Options',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (!isMobile) ...[
                          const SizedBox(width: 32),
                          AuraImage(
                            image: hero.image,
                            width: 200,
                            height: 200,
                            fit: BoxFit.cover,
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
          ] else if (_isOfflineMode && _vaultSongs.isEmpty) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 28),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: Colors.white.withOpacity(0.04),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF22D3EE).withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.cloud_off_rounded, color: Color(0xFF22D3EE), size: 40),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'No Offline Songs Available',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You are currently offline. Connect to Wi-Fi or mobile data to stream music, or download songs into your Vault when online.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.65), height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _loadFeed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF22D3EE),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Retry Connection', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      if (widget.onOpenLibrary != null) ...[
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: widget.onOpenLibrary,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: Colors.white.withOpacity(0.2)),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          icon: const Icon(Icons.folder_open_rounded, size: 18),
                          label: const Text('Open Library', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],

          // -------------------------------------------------------------- //
          // 1B. OFFLINE VAULT QUICK SHELF (WHEN OFFLINE)
          // -------------------------------------------------------------- //
          if (_isOfflineMode && _vaultSongs.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.download_done_rounded, size: 18, color: Color(0xFF22D3EE)),
                    const SizedBox(width: 6),
                    Text(
                      'Downloaded Vault (${_vaultSongs.length})',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ],
                ),
                if (widget.onOpenLibrary != null)
                  TextButton(
                    onPressed: widget.onOpenLibrary,
                    child: const Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF22D3EE))),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 185,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _vaultSongs.length,
                itemBuilder: (ctx, idx) {
                  final s = _vaultSongs[idx];
                  return _VaultSongCard(
                    song: s,
                    onTap: () => AudioPlayerService.instance.playSong(s, contextQueue: _vaultSongs, indexInQueue: idx),
                    onMore: () => AppleTrackMenu.show(context, s),
                  );
                },
              ),
            ),
            const SizedBox(height: 28),

            // Offline Playlists & Favorites Shortcuts
            const Row(
              children: [
                Icon(Icons.folder_special_rounded, size: 18, color: Color(0xFFA855F7)),
                SizedBox(width: 6),
                Text(
                  'Offline Playlists & Favorites',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _OfflineShortcutCard(
                    title: 'Liked Songs',
                    subtitle: '${StorageService.getFavorites().length} saved tracks',
                    icon: Icons.favorite_rounded,
                    accentColor: const Color(0xFFF43F5E),
                    onTap: widget.onOpenLibrary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _OfflineShortcutCard(
                    title: 'Local Vault',
                    subtitle: '${_vaultSongs.length} offline tracks',
                    icon: Icons.offline_pin_rounded,
                    accentColor: const Color(0xFF22D3EE),
                    onTap: widget.onOpenLibrary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
          ],

          // -------------------------------------------------------------- //
          // 2. RECENTLY PLAYED (SONGS & ALBUMS)
          // -------------------------------------------------------------- //
          Builder(
            builder: (context) {
              final allRecentSongs = StorageService.getRecents();
              final recentSongs = _isOfflineMode
                  ? allRecentSongs.where((s) => s.isLocal || _vaultSongs.any((v) => v.id == s.id)).take(15).toList()
                  : allRecentSongs.take(15).toList();
              final recentAlbums = _isOfflineMode ? <Album>[] : StorageService.getRecentAlbums().take(10).toList();
              if (recentSongs.isEmpty && recentAlbums.isEmpty) return const SizedBox.shrink();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.history_rounded, size: 18, color: Color(0xFF10B981)),
                          SizedBox(width: 6),
                          Text(
                            'Recently Played',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                        ],
                      ),
                      if (recentAlbums.isNotEmpty && recentSongs.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () => setState(() => _recentSubTab = 0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _recentSubTab == 0 ? const Color(0xFF10B981) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    'Songs',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: _recentSubTab == 0 ? FontWeight.w800 : FontWeight.w500,
                                      color: _recentSubTab == 0 ? Colors.black : Colors.white70,
                                    ),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _recentSubTab = 1),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _recentSubTab == 1 ? const Color(0xFF10B981) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    'Albums',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: _recentSubTab == 1 ? FontWeight.w800 : FontWeight.w500,
                                      color: _recentSubTab == 1 ? Colors.black : Colors.white70,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_recentSubTab == 0 && recentSongs.isNotEmpty)
                    SizedBox(
                      height: 145,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: recentSongs.length,
                        itemBuilder: (ctx, idx) {
                          final song = recentSongs[idx];
                          return _RecentSongCard(
                            song: song,
                            onPlay: () => AudioPlayerService.instance.playSong(song),
                            onMore: () => AppleTrackMenu.show(context, song),
                          );
                        },
                      ),
                    )
                  else if (recentAlbums.isNotEmpty)
                    SizedBox(
                      height: 155,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: recentAlbums.length,
                        itemBuilder: (ctx, idx) {
                          final album = recentAlbums[idx];
                          return _RecentAlbumCard(
                            album: album,
                            onTap: () => widget.onOpenAlbum?.call(album),
                          );
                        },
                      ),
                    )
                  else
                    const SizedBox.shrink(),

                  const SizedBox(height: 28),
                ],
              );
            },
          ),

          // -------------------------------------------------------------- //
          // 3. TOP ARTISTS SPOTLIGHT (ONLINE ONLY)
          // -------------------------------------------------------------- //
          if (!_isOfflineMode && topArtists.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded, size: 18, color: Color(0xFF06B6D4)),
                          SizedBox(width: 6),
                          Text(
                            'Top Artists',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                        ],
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Sorted by popularity',
                        style: TextStyle(fontSize: 11, color: Color(0xFFA1A1AA)),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenAllArtists,
                  child: const Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF06B6D4))),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Horizontal Artists List
            SizedBox(
              height: 130,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: topArtists.length + 1,
                itemBuilder: (context, idx) {
                  if (idx < topArtists.length) {
                    final artist = topArtists[idx];
                    return _ArtistAvatarCard(
                      artist: artist,
                      onTap: () => widget.onOpenArtist?.call(artist),
                    );
                  } else {
                    return _ViewAllArtistCard(
                      totalCount: topArtists.length,
                      onTap: widget.onOpenAllArtists,
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 28),
          ],

          // -------------------------------------------------------------- //
          // 4. CURATED PLAYLISTS & MOOD CAPSULES (ONLINE ONLY)
          // -------------------------------------------------------------- //
          if (!_isOfflineMode && curatedPlaylists.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.trending_up_rounded, size: 18, color: Color(0xFFF43F5E)),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Curated Playlists',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '1-click queue',
                  style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.4)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Grid of Curated Playlists (2 columns on mobile, 3 on desktop)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: curatedPlaylists.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isMobile ? 2 : 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: isMobile ? 180 : 165,
              ),
              itemBuilder: (context, idx) {
                final pl = curatedPlaylists[idx];
                final isLoading = _loadingPlaylistId == pl.id;
                return _CuratedPlaylistCard(
                  playlist: pl,
                  isLoading: isLoading,
                  onTap: () {
                    if (widget.onOpenPlaylist != null) {
                      widget.onOpenPlaylist!(pl);
                    } else {
                      _playCuratedPlaylist(pl);
                    }
                  },
                  onPlay: () => _playCuratedPlaylist(pl),
                );
              },
            ),
            const SizedBox(height: 28),
          ],

          // -------------------------------------------------------------- //
          // 5. TOP 20 WEEKLY CHARTS LIST (ONLINE ONLY)
          // -------------------------------------------------------------- //
          if (!_isOfflineMode && charts.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.local_fire_department_rounded, size: 19, color: Color(0xFFF59E0B)),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Weekly Top Charts',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                if (charts.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => AudioPlayerService.instance.playSong(charts.first, contextQueue: charts, indexInQueue: 0),
                    icon: const Icon(Icons.play_arrow_rounded, size: 16, color: Colors.white),
                    label: const Text('Play All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Numbered Song Cards 1..20
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: charts.length,
              itemBuilder: (context, idx) {
                final song = charts[idx];
                final isCurrent = AudioPlayerService.instance.currentSong?.id == song.id;
                final isAdded = _justAddedId == song.id;

                return _ChartSongRow(
                  rank: idx + 1,
                  song: song,
                  isCurrent: isCurrent,
                  isJustAdded: isAdded,
                  onPlay: () => AudioPlayerService.instance.playSong(song, contextQueue: charts, indexInQueue: idx),
                  onAddToQueue: () => _handleAddToQueue(song),
                );
              },
            ),
            const SizedBox(height: 40),
          ],
        ],
      ),
    );
  }
}

class _ArtistAvatarCard extends StatefulWidget {
  final Artist artist;
  final VoidCallback onTap;

  const _ArtistAvatarCard({required this.artist, required this.onTap});

  @override
  State<_ArtistAvatarCard> createState() => _ArtistAvatarCardState();
}

class _ArtistAvatarCardState extends State<_ArtistAvatarCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 95,
          margin: const EdgeInsets.only(right: 12),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isHovered ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.12),
                    width: _isHovered ? 2.5 : 1.5,
                  ),
                  boxShadow: _isHovered
                      ? [
                          BoxShadow(
                            color: const Color(0xFF22D3EE).withOpacity(0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : [],
                ),
                child: ClipOval(
                  child: AuraImage(
                    image: widget.artist.image,
                    width: 76,
                    height: 76,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _isHovered ? const Color(0xFF22D3EE) : const Color(0xFFE4E4E7),
                ),
              ),
              Text(
                widget.artist.followerCountFormatted,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 9.5,
                  fontFamily: 'monospace',
                  color: Color(0xFF71717A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewAllArtistCard extends StatefulWidget {
  final int totalCount;
  final VoidCallback? onTap;

  const _ViewAllArtistCard({required this.totalCount, this.onTap});

  @override
  State<_ViewAllArtistCard> createState() => _ViewAllArtistCardState();
}

class _ViewAllArtistCardState extends State<_ViewAllArtistCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: 95,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isHovered ? const Color(0xFF22D3EE) : const Color(0xFF141724),
                  border: Border.all(
                    color: _isHovered ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.18),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: _isHovered ? Colors.black : const Color(0xFF22D3EE),
                  size: 26,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'View All',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _isHovered ? const Color(0xFF22D3EE) : Colors.white,
                ),
              ),
              Text(
                '${widget.totalCount}+ Artists',
                style: const TextStyle(fontSize: 9.5, fontFamily: 'monospace', color: Color(0xFF71717A)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CuratedPlaylistCard extends StatefulWidget {
  final CuratedPlaylistInfo playlist;
  final bool isLoading;
  final VoidCallback onTap;
  final VoidCallback? onPlay;

  const _CuratedPlaylistCard({
    required this.playlist,
    required this.isLoading,
    required this.onTap,
    this.onPlay,
  });

  @override
  State<_CuratedPlaylistCard> createState() => _CuratedPlaylistCardState();
}

class _CuratedPlaylistCardState extends State<_CuratedPlaylistCard> {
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
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _isHovered ? Colors.white.withOpacity(0.25) : Colors.white.withOpacity(0.10),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Cover backdrop
              Positioned.fill(
                child: AuraImage(
                  image: pl.image,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF070709).withOpacity(0.95),
                        const Color(0xFF070709).withOpacity(0.65),
                      ],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                  ),
                ),
              ),

              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'PLAYLIST',
                        style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pl.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: _isHovered ? const Color(0xFF22D3EE) : Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          pl.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: Color(0xFFA1A1AA)),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                '35 Tracks',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10, fontFamily: 'monospace', color: Color(0xFF71717A)),
                              ),
                            ),
                            GestureDetector(
                              onTap: widget.onPlay ?? widget.onTap,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isHovered ? const Color(0xFF22D3EE) : Colors.white,
                                ),
                                child: widget.isLoading
                                    ? const Center(
                                        child: SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                                        ),
                                      )
                                    : Icon(
                                        Icons.play_arrow_rounded,
                                        size: 18,
                                        color: _isHovered ? Colors.black : Colors.black,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartSongRow extends StatefulWidget {
  final int rank;
  final Song song;
  final bool isCurrent;
  final bool isJustAdded;
  final VoidCallback onPlay;
  final VoidCallback onAddToQueue;

  const _ChartSongRow({
    required this.rank,
    required this.song,
    required this.isCurrent,
    required this.isJustAdded,
    required this.onPlay,
    required this.onAddToQueue,
  });

  @override
  State<_ChartSongRow> createState() => _ChartSongRowState();
}

class _ChartSongRowState extends State<_ChartSongRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AudioPlayerService.instance,
      builder: (context, _) {
        final player = AudioPlayerService.instance;
        final isCurrent = player.currentSong?.id == widget.song.id;
        final isPlaying = isCurrent && player.isPlaying;
        final isMobile = MediaQuery.of(context).size.width < 650;

        Color bg = const Color(0xFF10121C).withOpacity(0.65);
        Color borderColor = Colors.white.withOpacity(0.06);

        if (isCurrent) {
          bg = const Color(0xFF06B6D4).withOpacity(0.14);
          borderColor = const Color(0xFF22D3EE).withOpacity(0.5);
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
                // Rank Number or Active Equalizer
                SizedBox(
                  width: 28,
                  child: Center(
                    child: isCurrent
                        ? AuraEqualizerBars(
                            isPlaying: isPlaying,
                            size: 16,
                            color: const Color(0xFF22D3EE),
                          )
                        : Text(
                            '${widget.rank}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                              color: _isHovered ? const Color(0xFF22D3EE) : const Color(0xFF71717A),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 10),

                // Thumbnail
                AuraImage(
                  image: widget.song.image,
                  width: 44,
                  height: 44,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(width: 14),

                // Title + Artist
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
                            color: isCurrent
                                ? const Color(0xFF22D3EE)
                                : (_isHovered ? const Color(0xFF67E8F9) : Colors.white),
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

                // Play Count (Desktop only)
                if (!isMobile && widget.song.playCount != null) ...[
                  Text(
                    '${int.tryParse(widget.song.playCount!)?.toString() ?? widget.song.playCount} plays',
                    style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF71717A)),
                  ),
                  const SizedBox(width: 14),
                ],

                // 3-Dots Apple Context Menu
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white70, size: 20),
                  tooltip: 'Options',
                  onPressed: () => AppleTrackMenu.show(context, widget.song),
                ),

                // Play button
                IconButton(
                  onPressed: widget.onPlay,
                  icon: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCurrent ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.12),
                    ),
                    child: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 18,
                      color: isCurrent ? Colors.black : Colors.white,
                    ),
                  ),
                  tooltip: 'Play track',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RecentSongCard extends StatelessWidget {
  final Song song;
  final VoidCallback onPlay;
  final VoidCallback onMore;

  const _RecentSongCard({
    required this.song,
    required this.onPlay,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AudioPlayerService.instance,
      builder: (context, _) {
        final player = AudioPlayerService.instance;
        final isCurrent = player.currentSong?.id == song.id;
        final isPlaying = isCurrent && player.isPlaying;

        return GestureDetector(
          onTap: onPlay,
          child: Container(
            width: 104,
            margin: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: AuraImage(
                        image: song.image,
                        width: 104,
                        height: 104,
                      ),
                    ),
                    if (isCurrent)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: Colors.black.withOpacity(0.45),
                          ),
                          child: Center(
                            child: AuraEqualizerBars(
                              isPlaying: isPlaying,
                              size: 22,
                              color: const Color(0xFF10B981),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    color: isCurrent ? const Color(0xFF10B981) : Colors.white,
                  ),
                ),
                Text(
                  song.primaryArtist.isNotEmpty ? song.primaryArtist : song.artistDisplay,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RecentAlbumCard extends StatelessWidget {
  final Album album;
  final VoidCallback onTap;

  const _RecentAlbumCard({
    required this.album,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 108,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AuraImage(
                image: album.image,
                width: 108,
                height: 108,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              album.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              album.artist.isNotEmpty ? album.artist : album.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: Colors.white.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VaultSongCard extends StatefulWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback onMore;

  const _VaultSongCard({
    required this.song,
    required this.onTap,
    required this.onMore,
  });

  @override
  State<_VaultSongCard> createState() => _VaultSongCardState();
}

class _VaultSongCardState extends State<_VaultSongCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 130,
      margin: const EdgeInsets.only(right: 14),
      child: GestureDetector(
        onTap: widget.onTap,
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AuraImage(
                    image: widget.song.image,
                    width: 130,
                    height: 130,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF06B6D4),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF06B6D4).withOpacity(0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.play_arrow_rounded, size: 16, color: Colors.black),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'OFFLINE',
                        style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: Color(0xFF22D3EE)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                widget.song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
              ),
              Text(
                widget.song.artistDisplay,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFFA1A1AA)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineShortcutCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  const _OfflineShortcutCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Colors.white.withOpacity(0.05),
          border: Border.all(color: accentColor.withOpacity(0.3), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accentColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.6)),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.3), size: 20),
          ],
        ),
      ),
    );
  }
}
