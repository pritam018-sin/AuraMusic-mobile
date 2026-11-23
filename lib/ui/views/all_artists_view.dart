// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - All Artists View matching AuraMusic TabAllArtists.jsx

import 'package:flutter/material.dart';
import '../../models/artist_model.dart';
import '../../services/saavn_service.dart';

class AllArtistsView extends StatefulWidget {
  final ValueChanged<Artist> onSelectArtist;
  final VoidCallback onBack;

  const AllArtistsView({
    super.key,
    required this.onSelectArtist,
    required this.onBack,
  });

  @override
  State<AllArtistsView> createState() => _AllArtistsViewState();
}

class _AllArtistsViewState extends State<AllArtistsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Artist> _artists = [];
  bool _isLoading = true;
  int _currentPage = 1;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadArtists();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 250) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        _loadMoreArtists();
      }
    }
  }

  Future<void> _loadArtists([String query = '']) async {
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _hasMore = true;
      _isLoadingMore = false;
    });
    final clean = query.trim();
    final results = clean.isEmpty
        ? await SaavnService.getTopArtists(page: 1, limit: 30)
        : await SaavnService.searchArtists(clean, page: 1, limit: 30);
    if (mounted) {
      setState(() {
        _artists = results;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMoreArtists() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    final nextPage = _currentPage + 1;
    final clean = _searchController.text.trim();
    final more = clean.isEmpty
        ? await SaavnService.getTopArtists(page: nextPage, limit: 20)
        : await SaavnService.searchArtists(clean, page: nextPage, limit: 20);

    if (mounted) {
      if (more.isEmpty) {
        setState(() {
          _hasMore = false;
          _isLoadingMore = false;
        });
      } else {
        final existingIds = _artists.map((a) => a.id).toSet();
        final fresh = more.where((a) => !existingIds.contains(a.id)).toList();
        setState(() {
          _currentPage = nextPage;
          if (fresh.isEmpty) {
            _hasMore = false;
          } else {
            _artists.addAll(fresh);
          }
          _isLoadingMore = false;
        });
      }
    }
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
          // Header Bar
          if (isMobile) ...[
            Row(
              children: [
                IconButton(
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF22D3EE)),
                  tooltip: 'Back',
                ),
                const SizedBox(width: 8),
                const Text(
                  'All Artists',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0x3322D3EE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x6622D3EE)),
                  ),
                  child: Text(
                    '${_artists.length}',
                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF22D3EE), fontFamily: 'monospace'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF141724),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, size: 16, color: Color(0xFFA1A1AA)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onSubmitted: (v) => _loadArtists(v),
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Search artists...',
                        hintStyle: TextStyle(fontSize: 11.5, color: Color(0xFF71717A)),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        _loadArtists('');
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
                    IconButton(
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF22D3EE)),
                      tooltip: 'Back',
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'All Artists',
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0x3322D3EE),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0x6622D3EE)),
                              ),
                              child: Text(
                                '${_artists.length} Ranked',
                                style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF22D3EE), fontFamily: 'monospace'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Sorted by real-time AuraMusic follower popularity',
                          style: TextStyle(fontSize: 11.5, color: Color(0xFFA1A1AA)),
                        ),
                      ],
                    ),
                  ],
                ),

                // Search Input
                Container(
                  width: 260,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFF141724),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, size: 16, color: Color(0xFFA1A1AA)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onSubmitted: (v) => _loadArtists(v),
                          style: const TextStyle(fontSize: 12, color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Search artists...',
                            hintStyle: TextStyle(fontSize: 11.5, color: Color(0xFF71717A)),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      if (_searchController.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            _loadArtists('');
                          },
                          child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFFA1A1AA)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),

          // Artists Grid
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: Color(0xFF22D3EE)),
              ),
            )
          else ...[
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _artists.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isMobile ? 3 : 5,
                crossAxisSpacing: isMobile ? 10 : 18,
                mainAxisSpacing: isMobile ? 10 : 18,
                mainAxisExtent: isMobile ? 165 : 180,
              ),
              itemBuilder: (context, idx) {
                final artist = _artists[idx];
                return _ArtistGridCard(
                  artist: artist,
                  isMobile: isMobile,
                  onTap: () => widget.onSelectArtist(artist),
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

class _ArtistGridCard extends StatefulWidget {
  final Artist artist;
  final bool isMobile;
  final VoidCallback onTap;

  const _ArtistGridCard({
    required this.artist,
    this.isMobile = false,
    required this.onTap,
  });

  @override
  State<_ArtistGridCard> createState() => _ArtistGridCardState();
}

class _ArtistGridCardState extends State<_ArtistGridCard> {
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
          padding: EdgeInsets.all(widget.isMobile ? 10 : 14),
          decoration: BoxDecoration(
            color: _isHovered ? Colors.white.withOpacity(0.08) : const Color(0xFF10121C).withOpacity(0.70),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _isHovered ? const Color(0xFF22D3EE).withOpacity(0.4) : Colors.white.withOpacity(0.08),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: widget.isMobile ? 74 : 90,
                height: widget.isMobile ? 74 : 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isHovered ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.12),
                    width: _isHovered ? 2.5 : 1.5,
                  ),
                ),
                child: ClipOval(
                  child: Image.network(
                    widget.artist.image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1E2235)),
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
                  fontSize: widget.isMobile ? 11.5 : 12.5,
                  fontWeight: FontWeight.w700,
                  color: _isHovered ? const Color(0xFF22D3EE) : Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.artist.followerCountFormatted,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: Color(0xFF71717A)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
