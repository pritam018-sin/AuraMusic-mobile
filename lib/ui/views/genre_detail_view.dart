// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Multi-Tier Apple Music Styled Genre Hub (Trending, New Releases, All-Time Famous)

import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/album_model.dart';
import '../../models/artist_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../../services/storage_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';
import '../widgets/aura_loader.dart';

class GenreDetailView extends StatefulWidget {
  final Map<String, dynamic> genre;
  final VoidCallback onBack;
  final Function(Album)? onOpenAlbum;
  final Function(Artist)? onOpenArtist;

  const GenreDetailView({
    super.key,
    required this.genre,
    required this.onBack,
    this.onOpenAlbum,
    this.onOpenArtist,
  });

  @override
  State<GenreDetailView> createState() => _GenreDetailViewState();
}

class _GenreDetailViewState extends State<GenreDetailView> {
  List<Song> _trendingSongs = [];
  List<Song> _newReleases = [];
  List<Song> _famousSongs = [];
  List<Album> _albums = [];
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();
  List<Song> _filteredSongs = [];
  bool _isSearching = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _loadGenreContent();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGenreContent() async {
    setState(() => _isLoading = true);
    final query = widget.genre['query'] as String? ?? widget.genre['name'] as String;

    try {
      final results = await Future.wait([
        SaavnService.search('$query trending viral hits', limit: 15),
        SaavnService.search('latest new $query 2026', limit: 15),
        SaavnService.search('best all time famous $query superhits', limit: 15),
        SaavnService.searchAlbums(query, limit: 6),
      ]);

      if (mounted) {
        setState(() {
          _trendingSongs = results[0] as List<Song>;
          _newReleases = results[1] as List<Song>;
          _famousSongs = results[2] as List<Song>;
          _albums = results[3] as List<Album>;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onFilterChanged(String text) {
    _debounceTimer?.cancel();
    final clean = text.trim();
    if (clean.isEmpty) {
      setState(() {
        _isSearching = false;
        _filteredSongs = [];
      });
      return;
    }

    setState(() => _isSearching = true);

    // 1. Instant local matches for immediate feedback
    final allSongs = [..._trendingSongs, ..._newReleases, ..._famousSongs];
    final localMatches = allSongs.where((s) =>
      s.title.toLowerCase().contains(clean.toLowerCase()) ||
      s.artistDisplay.toLowerCase().contains(clean.toLowerCase())
    ).toList();

    setState(() => _filteredSongs = localMatches);

    // 2. Full-Catalog search across all millions of songs in this genre
    _debounceTimer = Timer(const Duration(milliseconds: 320), () async {
      final genreQuery = widget.genre['query'] as String? ?? widget.genre['name'] as String;
      final catalogResults = await SaavnService.search('$genreQuery $clean', limit: 35);
      if (mounted && _searchController.text.trim() == clean) {
        setState(() {
          final setIds = <String>{};
          final merged = <Song>[];
          for (var s in [...catalogResults, ...localMatches]) {
            if (!setIds.contains(s.id)) {
              setIds.add(s.id);
              merged.add(s);
            }
          }
          _filteredSongs = merged;
        });
      }
    });
  }

  List<Song> get _allGenreSongs => [..._trendingSongs, ..._newReleases, ..._famousSongs];

  void _playAll() {
    final list = _allGenreSongs;
    if (list.isNotEmpty) {
      AudioPlayerService.instance.playSong(list.first, contextQueue: list, indexInQueue: 0);
    }
  }

  void _shuffle() {
    final list = _allGenreSongs;
    if (list.isNotEmpty) {
      final shuffled = List<Song>.from(list)..shuffle();
      AudioPlayerService.instance.playSong(shuffled.first, contextQueue: shuffled, indexInQueue: 0);
    }
  }

  String _getGuaranteedCoverArt() {
    final direct = widget.genre['image'] as String? ?? '';
    if (direct.isNotEmpty && direct.startsWith('http')) return direct;
    if (_trendingSongs.isNotEmpty && _trendingSongs.first.image.isNotEmpty) {
      return _trendingSongs.first.image;
    }
    if (_famousSongs.isNotEmpty && _famousSongs.first.image.isNotEmpty) {
      return _famousSongs.first.image;
    }
    return 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=600&auto=format&fit=crop&q=80';
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 650;
    final color = widget.genre['color'] as Color? ?? const Color(0xFF06B6D4);
    final name = widget.genre['name'] as String? ?? 'Genre';
    final subtitle = widget.genre['subtitle'] as String? ?? 'Essential hits, new releases & legends';
    final coverArt = _getGuaranteedCoverArt();
    final artists = widget.genre['artists'] as List<Map<String, String>>? ?? [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _isLoading
          ? const Center(child: AuraLoader(size: 52, label: 'Curating genre...'))
          : CustomScrollView(
              slivers: [
                // 1. Top App Bar with Refresh
                SliverAppBar(
                  pinned: true,
                  backgroundColor: const Color(0xFF090A10).withOpacity(0.92),
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: widget.onBack,
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                      tooltip: 'Refresh Genre Tracks',
                      onPressed: _loadGenreContent,
                    ),
                  ],
                ),

                // 2. Hero Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 36, vertical: 14),
                    child: Column(
                      children: [
                        // Guaranteed Cover Art with Ambient Shadow
                        Container(
                          width: isMobile ? 180 : 210,
                          height: isMobile ? 180 : 210,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: color.withOpacity(0.35),
                                blurRadius: 32,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                AuraImage(
                                  image: coverArt,
                                  fit: BoxFit.cover,
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withOpacity(0.7),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 12,
                                  left: 12,
                                  right: 12,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: color.withOpacity(0.9),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'GENRE HUB',
                                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.black, letterSpacing: 1),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Title & Subtitle
                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: Colors.white.withOpacity(0.6)),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_allGenreSongs.length} Curated Tracks • Updated Daily',
                          style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 16),

                        // Play All & Shuffle Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton.icon(
                              onPressed: _playAll,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: color,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.play_arrow_rounded, size: 20),
                              label: const Text('Play All', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: _shuffle,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(color: Colors.white.withOpacity(0.18)),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                              ),
                              icon: const Icon(Icons.shuffle_rounded, size: 18),
                              label: const Text('Shuffle', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. Simple In-Genre Search Bar
                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141724),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, size: 18, color: color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: _onFilterChanged,
                            style: const TextStyle(fontSize: 13, color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Search within $name...',
                              hintStyle: const TextStyle(color: Color(0xFF71717A), fontSize: 12.5),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              _onFilterChanged('');
                            },
                            child: const Icon(Icons.close_rounded, size: 16, color: Color(0xFFA1A1AA)),
                          ),
                      ],
                    ),
                  ),
                ),

                // 4. Main Body: Filter Results OR 3-Tier Genre Structure
                if (_isSearching) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 8),
                      child: Text(
                        'Found ${_filteredSongs.length} matching in $name',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white70),
                      ),
                    ),
                  ),
                  _buildTrackSliverList(_filteredSongs, color, isMobile),
                ] else ...[
                  // --- SECTION 1: TRENDING NOW (TOP 15) ---
                  if (_trendingSongs.isNotEmpty) ...[
                    _buildSectionHeader('🔥 Trending Now', '${_trendingSongs.length} Tracks', () {
                      AudioPlayerService.instance.playSong(_trendingSongs.first, contextQueue: _trendingSongs, indexInQueue: 0);
                    }, color, isMobile),
                    _buildTrackSliverList(_trendingSongs, color, isMobile),
                  ],

                  // --- SECTION 2: NEW RELEASES 2026 (LATEST 15) ---
                  if (_newReleases.isNotEmpty) ...[
                    _buildSectionHeader('✨ New Releases 2026', '${_newReleases.length} Tracks', () {
                      AudioPlayerService.instance.playSong(_newReleases.first, contextQueue: _newReleases, indexInQueue: 0);
                    }, color, isMobile),
                    _buildTrackSliverList(_newReleases, color, isMobile),
                  ],

                  // --- SECTION 3: ALL-TIME FAMOUS (TOP 15) ---
                  if (_famousSongs.isNotEmpty) ...[
                    _buildSectionHeader('👑 All-Time Famous Anthems', '${_famousSongs.length} Tracks', () {
                      AudioPlayerService.instance.playSong(_famousSongs.first, contextQueue: _famousSongs, indexInQueue: 0);
                    }, color, isMobile),
                    _buildTrackSliverList(_famousSongs, color, isMobile),
                  ],

                  // --- TOP GENRE ARTISTS ---
                  if (artists.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 12),
                        child: const Text(
                          'Genre Superstars',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 110,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36),
                          itemCount: artists.length,
                          itemBuilder: (context, idx) {
                            final a = artists[idx];
                            final artistObj = Artist(
                              id: 'genre_art_$idx',
                              name: a['name'] ?? '',
                              image: a['image'] ?? '',
                              query: '${a['name']} hits',
                            );

                            return GestureDetector(
                              onTap: () {
                                StorageService.addRecentArtist(artistObj);
                                widget.onOpenArtist?.call(artistObj);
                              },
                              child: Container(
                                margin: const EdgeInsets.only(right: 14),
                                width: 76,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CircleAvatar(
                                      radius: 30,
                                      backgroundColor: const Color(0xFF1E293B),
                                      backgroundImage: NetworkImage(a['image'] ?? ''),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      a['name'] ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],

                  // --- ESSENTIAL ALBUMS ---
                  if (_albums.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 14),
                        child: const Text(
                          'Essential Albums',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isMobile ? 2 : 4,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.8,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final album = _albums[index];
                            return GestureDetector(
                              onTap: () {
                                StorageService.addRecentAlbum(album);
                                widget.onOpenAlbum?.call(album);
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10121F),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                                        child: AuraImage(
                                          image: album.image,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            album.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Colors.white),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            album.artist.isNotEmpty ? album.artist : album.year,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 10.5, color: Colors.white.withOpacity(0.5)),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          childCount: _albums.length,
                        ),
                      ),
                    ),
                  ],
                ],

                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
    );
  }

  Widget _buildSectionHeader(String title, String count, VoidCallback onPlay, Color color, bool isMobile) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(isMobile ? 16 : 36, 16, isMobile ? 16 : 36, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                Text(
                  count,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF71717A)),
                ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: onPlay,
              style: ElevatedButton.styleFrom(
                backgroundColor: color.withOpacity(0.18),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              icon: Icon(Icons.play_arrow_rounded, size: 16, color: color),
              label: const Text('Play All', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackSliverList(List<Song> songs, Color color, bool isMobile) {
    return ListenableBuilder(
      listenable: AudioPlayerService.instance,
      builder: (context, _) {
        final player = AudioPlayerService.instance;
        return SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, idx) {
                final song = songs[idx];
                final isCurrent = player.currentSong?.id == song.id;
                final isPlaying = isCurrent && player.isPlaying;

                return Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: isCurrent ? color.withOpacity(0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isCurrent ? Border.all(color: color.withOpacity(0.35)) : null,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 22,
                          child: Center(
                            child: isCurrent
                                ? AuraEqualizerBars(
                                    isPlaying: isPlaying,
                                    size: 14,
                                    color: color,
                                  )
                                : Text(
                                    '${idx + 1}',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.4),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: AuraImage(
                            image: song.image,
                            width: 44,
                            height: 44,
                          ),
                        ),
                      ],
                    ),
                    title: Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isCurrent ? color : Colors.white,
                        fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      song.artistDisplay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 11.5),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          song.durationFormatted,
                          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11.5, fontFamily: 'monospace'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.more_vert_rounded, color: Colors.white70, size: 20),
                          onPressed: () => AppleTrackMenu.show(
                            context,
                            song,
                            onOpenAlbum: widget.onOpenAlbum,
                            onOpenArtist: widget.onOpenArtist,
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      AudioPlayerService.instance.playSong(song, contextQueue: songs, indexInQueue: idx);
                    },
                  ),
                );
              },
              childCount: songs.length,
            ),
          ),
        );
      },
    );
  }
}
