// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Artist Detail View matching AuraMusic TabArtistDetail.jsx

import 'package:flutter/material.dart';
import '../../models/artist_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';

class ArtistDetailView extends StatefulWidget {
  final Artist artist;
  final VoidCallback onBack;

  const ArtistDetailView({
    super.key,
    required this.artist,
    required this.onBack,
  });

  @override
  State<ArtistDetailView> createState() => _ArtistDetailViewState();
}

class _ArtistDetailViewState extends State<ArtistDetailView> {
  final TextEditingController _artistSearchCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Song> _songs = [];
  String _searchFilter = '';
  bool _isLoading = true;
  bool _isSearchingOnline = false;
  String? _justAddedId;
  int _currentPage = 1;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadArtistSongs();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _artistSearchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 250) {
      if (!_isLoading && !_isSearchingOnline && !_isLoadingMore && _hasMore) {
        _loadMoreSongs();
      }
    }
  }

  Future<void> _loadArtistSongs() async {
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _hasMore = true;
      _isLoadingMore = false;
    });
    final results = await SaavnService.search('${widget.artist.name} hits', page: 1, limit: 20);
    if (mounted) {
      setState(() {
        _songs = results;
        _isLoading = false;
      });
    }
  }

  Future<void> _searchArtistOnline(String query) async {
    if (query.trim().isEmpty) {
      _loadArtistSongs();
      return;
    }
    setState(() {
      _isSearchingOnline = true;
      _currentPage = 1;
      _hasMore = true;
      _isLoadingMore = false;
    });
    final results = await SaavnService.search('${widget.artist.name} ${query.trim()}', page: 1, limit: 20);
    if (mounted) {
      setState(() {
        _songs = results;
        _isSearchingOnline = false;
      });
    }
  }

  Future<void> _loadMoreSongs() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    final nextPage = _currentPage + 1;
    final onlineQuery = _artistSearchCtrl.text.trim();
    final searchQuery = onlineQuery.isNotEmpty
        ? '${widget.artist.name} $onlineQuery'
        : '${widget.artist.name} hits';

    final more = await SaavnService.search(searchQuery, page: nextPage, limit: 20);
    if (mounted) {
      if (more.isEmpty) {
        setState(() {
          _hasMore = false;
          _isLoadingMore = false;
        });
      } else {
        final existingIds = _songs.map((s) => s.id).toSet();
        final fresh = more.where((s) => !existingIds.contains(s.id)).toList();
        setState(() {
          _currentPage = nextPage;
          if (fresh.isEmpty) {
            _hasMore = false;
          } else {
            _songs.addAll(fresh);
          }
          _isLoadingMore = false;
        });
      }
    }
  }

  List<Song> get _displayedSongs {
    if (_searchFilter.trim().isEmpty) return _songs;
    final q = _searchFilter.trim().toLowerCase();
    return _songs.where((s) {
      return s.title.toLowerCase().contains(q) ||
          s.album.toLowerCase().contains(q) ||
          s.artistDisplay.toLowerCase().contains(q);
    }).toList();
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
    final isMobile = MediaQuery.of(context).size.width < 700;

    return SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 36,
        vertical: isMobile ? 16 : 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back button
          Row(
            children: [
              IconButton(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF22D3EE)),
                tooltip: 'Back',
              ),
              const SizedBox(width: 8),
              const Text('Back', style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),

          // Artist Banner
          Container(
            padding: EdgeInsets.all(isMobile ? 18 : 28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.network(
                    widget.artist.image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: const Color(0xFF141724)),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF070709).withOpacity(0.96),
                          const Color(0xFF070709).withOpacity(0.85),
                          const Color(0xFF070709).withOpacity(0.60),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                    ),
                  ),
                ),

                Row(
                  children: [
                    Container(
                      width: isMobile ? 90 : 120,
                      height: isMobile ? 90 : 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF22D3EE), width: 3),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFF22D3EE).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.network(
                          widget.artist.image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1E2235)),
                        ),
                      ),
                    ),
                    SizedBox(width: isMobile ? 16 : 24),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0x3322D3EE),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('VERIFIED ARTIST', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Color(0xFF22D3EE))),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: isMobile ? 22 : 32, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.artist.followerCountFormatted,
                            style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFFA1A1AA)),
                          ),
                          const SizedBox(height: 12),

                          if (_songs.isNotEmpty)
                            ElevatedButton.icon(
                              onPressed: () => AudioPlayerService.instance.playSong(_songs.first, contextQueue: _songs, indexInQueue: 0),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF22D3EE),
                                foregroundColor: Colors.black,
                                padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 20, vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                              label: const Text('Play Top Hits', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Discography Song List
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: Color(0xFF22D3EE)),
              ),
            )
          else ...[
            // Header Row: Title & Artist Personal Search Bar
            if (isMobile) ...[
              Row(
                children: [
                  Text(
                    _searchFilter.isEmpty ? 'Popular Tracks' : 'Search Results',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0x3322D3EE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_displayedSongs.length}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF22D3EE)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF141724),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, size: 16, color: Color(0xFF22D3EE)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _artistSearchCtrl,
                        onChanged: (val) => setState(() => _searchFilter = val),
                        onSubmitted: (val) => _searchArtistOnline(val),
                        style: const TextStyle(fontSize: 12, color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Search in ${widget.artist.name} songs...',
                          hintStyle: const TextStyle(fontSize: 11.5, color: Color(0xFF71717A)),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    if (_isSearchingOnline)
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF22D3EE)),
                      )
                    else if (_artistSearchCtrl.text.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _artistSearchCtrl.clear();
                          setState(() => _searchFilter = '');
                          _loadArtistSongs();
                        },
                        child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFFA1A1AA)),
                      ),
                  ],
                ),
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        _searchFilter.isEmpty ? 'Popular Tracks' : 'Search Results',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0x3322D3EE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_displayedSongs.length}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF22D3EE)),
                        ),
                      ),
                    ],
                  ),

                  // Artist-Specific Search Box
                  Container(
                    width: 300,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF141724),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.12)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, size: 16, color: Color(0xFF22D3EE)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _artistSearchCtrl,
                            onChanged: (val) => setState(() => _searchFilter = val),
                            onSubmitted: (val) => _searchArtistOnline(val),
                            style: const TextStyle(fontSize: 12, color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Search in ${widget.artist.name} songs...',
                              hintStyle: const TextStyle(fontSize: 11.5, color: Color(0xFF71717A)),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_isSearchingOnline)
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF22D3EE)),
                          )
                        else if (_artistSearchCtrl.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _artistSearchCtrl.clear();
                              setState(() => _searchFilter = '');
                              _loadArtistSongs();
                            },
                            child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFFA1A1AA)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),

            if (_displayedSongs.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.music_off_rounded, size: 40, color: Color(0xFF71717A)),
                      const SizedBox(height: 12),
                      Text(
                        'No songs found matching "$_searchFilter" in loaded discography',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => _searchArtistOnline(_searchFilter),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF22D3EE),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.travel_explore_rounded, size: 16),
                        label: Text('Search Live Catalog for "${widget.artist.name} $_searchFilter"', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _displayedSongs.length,
                itemBuilder: (context, idx) {
                  final song = _displayedSongs[idx];
                  final isCurrent = AudioPlayerService.instance.currentSong?.id == song.id;
                  final isAdded = _justAddedId == song.id;

                  return _ArtistSongRow(
                    song: song,
                    index: idx + 1,
                    isCurrent: isCurrent,
                    isJustAdded: isAdded,
                    onPlay: () => AudioPlayerService.instance.playSong(song, contextQueue: _displayedSongs, indexInQueue: idx),
                    onAddToQueue: () => _handleAddToQueue(song),
                  );
                },
              ),
          ],
          if (_isLoadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF22D3EE)),
                ),
              ),
            ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _ArtistSongRow extends StatefulWidget {
  final Song song;
  final int index;
  final bool isCurrent;
  final bool isJustAdded;
  final VoidCallback onPlay;
  final VoidCallback onAddToQueue;

  const _ArtistSongRow({
    required this.song,
    required this.index,
    required this.isCurrent,
    required this.isJustAdded,
    required this.onPlay,
    required this.onAddToQueue,
  });

  @override
  State<_ArtistSongRow> createState() => _ArtistSongRowState();
}

class _ArtistSongRowState extends State<_ArtistSongRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AudioPlayerService.instance,
      builder: (context, _) {
        final player = AudioPlayerService.instance;
        final isCurrent = player.currentSong?.id == widget.song.id;
        final isPlaying = isCurrent && player.isPlaying;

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
                            '${widget.index}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFF71717A)),
                          ),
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

                Text(
                  widget.song.durationFormatted,
                  style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFFA1A1AA)),
                ),
                // 3-Dots Apple Context Menu
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white70, size: 20),
                  tooltip: 'Options',
                  onPressed: () => AppleTrackMenu.show(context, widget.song),
                ),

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
