// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Search View with Pure Keywords History, Recently Searched Songs/Artists/Albums & Conditional Doodle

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

enum SearchCategory { songs, albums, artists }

class SearchView extends StatefulWidget {
  final String? initialQuery;
  final Function(Album)? onOpenAlbum;
  final Function(Artist)? onOpenArtist;

  const SearchView({
    super.key,
    this.initialQuery,
    this.onOpenAlbum,
    this.onOpenArtist,
  });

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final TextEditingController _controller;
  final ScrollController _scrollController = ScrollController();
  SearchCategory _activeCategory = SearchCategory.songs;

  List<Song> _songResults = [];
  List<Album> _albumResults = [];
  List<Artist> _artistResults = [];
  bool _isLoading = false;
  int _searchPage = 1;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _controller = TextEditingController(text: widget.initialQuery ?? '');
    if (_controller.text.trim().isNotEmpty) {
      _executeSearch(_controller.text.trim(), saveHistory: false);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 250) {
      if (!_isLoading && !_isLoadingMore && _hasMore && _controller.text.trim().isNotEmpty) {
        _loadMoreSearchResults();
      }
    }
  }

  void _onQueryChanged(String query) {
    _debounceTimer?.cancel();
    final clean = query.trim();
    if (clean.isEmpty) {
      setState(() {
        _songResults = [];
        _albumResults = [];
        _artistResults = [];
        _isLoading = false;
        _isLoadingMore = false;
        _hasMore = true;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 320), () {
      _executeSearch(clean, saveHistory: false);
    });
  }

  Future<void> _executeSearch(String query, {bool saveHistory = true}) async {
    final clean = query.trim();
    if (clean.isEmpty) return;

    if (saveHistory) {
      StorageService.addRecentSearch(clean);
    }

    setState(() {
      _isLoading = true;
      _searchPage = 1;
      _hasMore = true;
      _isLoadingMore = false;
    });

    try {
      if (_activeCategory == SearchCategory.songs) {
        final songs = await SaavnService.search(clean, page: 1, limit: 20);
        if (mounted) setState(() => _songResults = songs);
      } else if (_activeCategory == SearchCategory.albums) {
        final albums = await SaavnService.searchAlbums(clean, page: 1, limit: 20);
        if (mounted) setState(() => _albumResults = albums);
      } else if (_activeCategory == SearchCategory.artists) {
        final artists = await SaavnService.searchArtists(clean, page: 1, limit: 20);
        if (mounted) setState(() => _artistResults = artists);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreSearchResults() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    final nextPage = _searchPage + 1;
    final clean = _controller.text.trim();

    try {
      if (_activeCategory == SearchCategory.songs) {
        final more = await SaavnService.search(clean, page: nextPage, limit: 20);
        if (mounted) {
          if (more.isEmpty) {
            setState(() { _hasMore = false; _isLoadingMore = false; });
          } else {
            final existing = _songResults.map((s) => s.id).toSet();
            final fresh = more.where((s) => !existing.contains(s.id)).toList();
            setState(() {
              _searchPage = nextPage;
              if (fresh.isEmpty) _hasMore = false;
              else _songResults.addAll(fresh);
              _isLoadingMore = false;
            });
          }
        }
      } else if (_activeCategory == SearchCategory.albums) {
        final more = await SaavnService.searchAlbums(clean, page: nextPage, limit: 20);
        if (mounted) {
          if (more.isEmpty) {
            setState(() { _hasMore = false; _isLoadingMore = false; });
          } else {
            final existing = _albumResults.map((a) => a.id).toSet();
            final fresh = more.where((a) => !existing.contains(a.id)).toList();
            setState(() {
              _searchPage = nextPage;
              if (fresh.isEmpty) _hasMore = false;
              else _albumResults.addAll(fresh);
              _isLoadingMore = false;
            });
          }
        }
      } else if (_activeCategory == SearchCategory.artists) {
        final more = await SaavnService.searchArtists(clean, page: nextPage, limit: 20);
        if (mounted) {
          if (more.isEmpty) {
            setState(() { _hasMore = false; _isLoadingMore = false; });
          } else {
            final existing = _artistResults.map((a) => a.id).toSet();
            final fresh = more.where((a) => !existing.contains(a.id)).toList();
            setState(() {
              _searchPage = nextPage;
              if (fresh.isEmpty) _hasMore = false;
              else _artistResults.addAll(fresh);
              _isLoadingMore = false;
            });
          }
        }
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _onCategoryChanged(SearchCategory cat) {
    if (_activeCategory == cat) return;
    setState(() => _activeCategory = cat);
    if (_controller.text.trim().isNotEmpty) {
      _executeSearch(_controller.text.trim(), saveHistory: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 650;
    final isQueryEmpty = _controller.text.trim().isEmpty;

    return SingleChildScrollView(
      controller: _scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 36,
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Search Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF141724),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, size: 22, color: Color(0xFF06B6D4)),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onChanged: _onQueryChanged,
                    onSubmitted: (v) => _executeSearch(v, saveHistory: true),
                    style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500),
                    decoration: const InputDecoration(
                      hintText: 'Search songs, albums, artists, or vibe...',
                      hintStyle: TextStyle(color: Color(0xFF71717A), fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                if (_isLoading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06B6D4)),
                  )
                else if (_controller.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFFA1A1AA)),
                    onPressed: () {
                      _debounceTimer?.cancel();
                      _controller.clear();
                      setState(() {
                        _songResults = [];
                        _albumResults = [];
                        _artistResults = [];
                        _isLoading = false;
                      });
                    },
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 2. Category Selector Chips (Songs | Albums | Artists)
          Row(
            children: [
              _buildCategoryChip('Songs', SearchCategory.songs),
              const SizedBox(width: 8),
              _buildCategoryChip('Albums', SearchCategory.albums),
              const SizedBox(width: 8),
              _buildCategoryChip('Artists', SearchCategory.artists),
            ],
          ),

          const SizedBox(height: 14),

          // 3. Recent Search Keywords Chips (when keywords exist)
          _buildRecentKeywordsBar(),

          const SizedBox(height: 16),

          // 4. Main Content Area
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(48),
                child: CircularProgressIndicator(color: Color(0xFF06B6D4)),
              ),
            )
          else if (isQueryEmpty)
            _buildEmptyStateContent(isMobile)
          else if (_activeCategory == SearchCategory.songs)
            _buildSongResults()
          else if (_activeCategory == SearchCategory.albums)
            _buildAlbumResults(isMobile)
          else if (_activeCategory == SearchCategory.artists)
            _buildArtistResults(isMobile),

          if (_isLoadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF06B6D4)),
                ),
              ),
            ),

          const SizedBox(height: 100), // bottom player spacing
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String title, SearchCategory category) {
    final isSelected = _activeCategory == category;
    return GestureDetector(
      onTap: () => _onCategoryChanged(category),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF06B6D4) : const Color(0xFF161928),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF06B6D4) : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.black : Colors.white70,
          ),
        ),
      ),
    );
  }

  // --- RECENT SEARCH KEYWORDS BAR ---
  Widget _buildRecentKeywordsBar() {
    final keywords = StorageService.getRecentSearches();
    if (keywords.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.history_rounded, size: 15, color: Color(0xFF06B6D4)),
                const SizedBox(width: 6),
                const Text(
                  'Recent Searches',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFA1A1AA)),
                ),
              ],
            ),
            GestureDetector(
              onTap: () async {
                await StorageService.clearRecentSearches();
                setState(() {});
              },
              child: const Text(
                'Clear All',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF06B6D4)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: keywords.map((query) {
              return Container(
                margin: const EdgeInsets.only(right: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    _controller.text = query;
                    _executeSearch(query, saveHistory: true);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141724),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          query,
                          style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () async {
                            await StorageService.removeRecentSearch(query);
                            setState(() {});
                          },
                          child: const Icon(Icons.close_rounded, size: 13, color: Color(0xFF71717A)),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // --- EMPTY STATE: EITHER RECENTLY SEARCHED ITEMS OR FUNNY DOODLE (ONLY IF ZERO HISTORY) ---
  Widget _buildEmptyStateContent(bool isMobile) {
    final recentKeywords = StorageService.getRecentSearches();

    if (_activeCategory == SearchCategory.songs) {
      final searchedSongs = StorageService.getRecentSearchedSongs();
      if (searchedSongs.isNotEmpty) {
        return _buildRecentlySearchedSongsList(searchedSongs);
      }
      if (recentKeywords.isNotEmpty) {
        return const SizedBox.shrink();
      }
      // Zero history: show funny music mascot doodle
      return _buildFunnyMusicDoodle();
    } else if (_activeCategory == SearchCategory.artists) {
      final recentArtists = StorageService.getRecentArtists();
      if (recentArtists.isNotEmpty) {
        return _buildRecentlySearchedArtistsGrid(recentArtists, isMobile);
      }
      if (recentKeywords.isNotEmpty) {
        return const SizedBox.shrink();
      }
      return _buildFunnyMusicDoodle();
    } else {
      final recentAlbums = StorageService.getRecentAlbums();
      if (recentAlbums.isNotEmpty) {
        return _buildRecentlySearchedAlbumsGrid(recentAlbums, isMobile);
      }
      if (recentKeywords.isNotEmpty) {
        return const SizedBox.shrink();
      }
      return _buildFunnyMusicDoodle();
    }
  }

  Widget _buildRecentlySearchedSongsList(List<Song> songs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recently Searched Songs',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            GestureDetector(
              onTap: () async {
                await StorageService.clearRecentSearchedSongs();
                setState(() {});
              },
              child: const Text(
                'Clear',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF06B6D4)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: AudioPlayerService.instance,
          builder: (context, _) {
            final player = AudioPlayerService.instance;
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: songs.length,
              itemBuilder: (context, idx) {
                final song = songs[idx];
                final isCurrent = player.currentSong?.id == song.id;
                final isPlaying = isCurrent && player.isPlaying;

                return Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: isCurrent ? const Color(0xFF06B6D4).withOpacity(0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isCurrent ? Border.all(color: const Color(0xFF06B6D4).withOpacity(0.35)) : null,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    leading: Stack(
                      alignment: Alignment.center,
                      children: [
                        AuraImage(
                          image: song.image,
                          width: 44,
                          height: 44,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        if (isCurrent)
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: AuraEqualizerBars(
                                isPlaying: isPlaying,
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
                        color: isCurrent ? const Color(0xFF06B6D4) : Colors.white,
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
                      StorageService.addRecentSearchedSong(song);
                      AudioPlayerService.instance.playSong(song);
                    },
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecentlySearchedArtistsGrid(List<Artist> artists, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recently Searched Artists',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isMobile ? 3 : 5,
            crossAxisSpacing: 12,
            mainAxisSpacing: 16,
            childAspectRatio: 0.82,
          ),
          itemCount: artists.length,
          itemBuilder: (context, index) {
            final artist = artists[index];
            return GestureDetector(
              onTap: () {
                StorageService.addRecentArtist(artist);
                widget.onOpenArtist?.call(artist);
              },
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: AuraImage(
                        image: artist.image,
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    artist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Colors.white),
                  ),
                  Text(
                    artist.followerCountFormatted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.4)),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecentlySearchedAlbumsGrid(List<Album> albums, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recently Searched Albums',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isMobile ? 2 : 4,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 0.78,
          ),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];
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
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            album.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            album.artist.isNotEmpty ? album.artist : album.year,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.5)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // --- FUNNY / CUTE MUSIC DOODLE (ONLY WHEN ZERO HISTORY) ---
  Widget _buildFunnyMusicDoodle() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 40, bottom: 60),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF06B6D4).withOpacity(0.2),
                        const Color(0xFFF43F5E).withOpacity(0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    color: const Color(0xFF141724),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF06B6D4).withOpacity(0.4), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF06B6D4).withOpacity(0.25),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.headphones_rounded,
                      size: 46,
                      color: Color(0xFF06B6D4),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 18,
                  child: Text(
                    '♪',
                    style: TextStyle(
                      fontSize: 24,
                      color: const Color(0xFFF43F5E).withOpacity(0.8),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  left: 14,
                  child: Text(
                    '♬',
                    style: TextStyle(
                      fontSize: 22,
                      color: const Color(0xFF06B6D4).withOpacity(0.8),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Positioned(
                  top: 14,
                  left: 20,
                  child: Text(
                    '♫',
                    style: TextStyle(
                      fontSize: 20,
                      color: const Color(0xFFEAB308).withOpacity(0.8),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              "Shhh... it's too quiet in here! 🎧",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Feed me a song title, artist, or whatever beat\nis stuck in your head!",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Colors.white.withOpacity(0.55),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF10121F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              child: Text(
                '🔥 Bollywood • Bhojpuri Bangers • Midnight Lo-Fi',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF06B6D4).withOpacity(0.85),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- SEARCH RESULTS LISTS ---
  Widget _buildSongResults() {
    if (_songResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text('No tracks found for "${_controller.text}"', style: TextStyle(color: Colors.white.withOpacity(0.4))),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Found ${_songResults.length} Songs',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            ElevatedButton.icon(
              onPressed: () {
                StorageService.addRecentSearch(_controller.text.trim());
                if (_songResults.isNotEmpty) {
                  StorageService.addRecentSearchedSong(_songResults.first);
                }
                AudioPlayerService.instance.playSong(
                  _songResults.first,
                  contextQueue: _songResults,
                  indexInQueue: 0,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.08),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 16),
              label: const Text('Play All', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: AudioPlayerService.instance,
          builder: (context, _) {
            final player = AudioPlayerService.instance;
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _songResults.length,
              itemBuilder: (context, idx) {
                final song = _songResults[idx];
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    leading: Stack(
                      alignment: Alignment.center,
                      children: [
                        AuraImage(
                          image: song.image,
                          width: 44,
                          height: 44,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        if (isCurrent)
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: AuraEqualizerBars(
                                isPlaying: isPlaying,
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
                        color: isCurrent ? const Color(0xFF06B6D4) : Colors.white,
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
                          tooltip: 'Options',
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
                      StorageService.addRecentSearch(_controller.text.trim());
                      StorageService.addRecentSearchedSong(song);
                      AudioPlayerService.instance.playSong(song);
                    },
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildAlbumResults(bool isMobile) {
    if (_albumResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text('No albums found for "${_controller.text}"', style: TextStyle(color: Colors.white.withOpacity(0.4))),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isMobile ? 2 : 4,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.78,
      ),
      itemCount: _albumResults.length,
      itemBuilder: (context, index) {
        final album = _albumResults[index];
        return GestureDetector(
          onTap: () {
            StorageService.addRecentSearch(_controller.text.trim());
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
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        album.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        album.artist.isNotEmpty ? album.artist : album.year,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.5)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildArtistResults(bool isMobile) {
    if (_artistResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text('No artists found for "${_controller.text}"', style: TextStyle(color: Colors.white.withOpacity(0.4))),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isMobile ? 3 : 5,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
        childAspectRatio: 0.82,
      ),
      itemCount: _artistResults.length,
      itemBuilder: (context, index) {
        final artist = _artistResults[index];
        return GestureDetector(
          onTap: () {
            StorageService.addRecentSearch(_controller.text.trim());
            StorageService.addRecentArtist(artist);
            widget.onOpenArtist?.call(artist);
          },
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: AuraImage(
                    image: artist.image,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Colors.white),
              ),
            ],
          ),
        );
      },
    );
  }
}
