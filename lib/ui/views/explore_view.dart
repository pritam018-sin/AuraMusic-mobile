// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Styled "Explore & Charts" View

import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/album_model.dart';
import '../../models/artist_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';
import 'genre_detail_view.dart';
import 'reels_discovery_view.dart';

class ExploreView extends StatefulWidget {
  final Function(Album)? onOpenAlbum;
  final Function(Artist)? onOpenArtist;
  final Function(bool)? onToggleReels;

  const ExploreView({super.key, this.onOpenAlbum, this.onOpenArtist, this.onToggleReels});

  @override
  State<ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<ExploreView> {
  String _selectedChart = 'weekly';
  List<Song> _chartSongs = [];
  bool _isLoadingChart = true;
  Map<String, dynamic>? _selectedGenre;
  bool _isReelsMode = false;
  String? _reelsSeedQuery;

  // Sonic Time Machine Eras State
  int _selectedEraIndex = 0;
  List<Song> _eraSongs = [];
  bool _isLoadingEra = false;

  void _openReels({String? seedQuery}) {
    setState(() {
      _isReelsMode = true;
      _reelsSeedQuery = seedQuery;
    });
    widget.onToggleReels?.call(true);
  }

  void _closeReels() {
    setState(() {
      _isReelsMode = false;
      _reelsSeedQuery = null;
    });
    widget.onToggleReels?.call(false);
  }

  final List<Map<String, dynamic>> _charts = [
    {
      'id': 'weekly',
      'title': 'India Top 50',
      'subtitle': 'Most played tracks across India this week',
      'icon': Icons.local_fire_department_rounded,
      'color': const Color(0xFFF59E0B),
      'image': 'https://c.saavncdn.com/editorial/Hindi-IndiaSuperhitsTop50_20261002022633.jpg',
    },
    {
      'id': 'trending',
      'title': 'Trending Today',
      'subtitle': 'Daily viral audio sensations on social reels',
      'icon': Icons.trending_up_rounded,
      'color': const Color(0xFF06B6D4),
      'image': 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=600&auto=format&fit=crop&q=80',
    },
    {
      'id': 'monthly',
      'title': 'Romance & Love',
      'subtitle': 'Top streamed romantic soulful duets',
      'icon': Icons.favorite_rounded,
      'color': const Color(0xFFF43F5E),
      'image': 'https://c.saavncdn.com/editorial/MostStreamedLoveSongs-Hindi_20260824045054.jpg',
    },
    {
      'id': 'nostalgia',
      'title': '90s Golden Era',
      'subtitle': 'Evergreen melodies from Kishore to Kumar Sanu',
      'icon': Icons.radio_rounded,
      'color': const Color(0xFF8B5CF6),
      'image': 'https://images.unsplash.com/photo-1461360370896-922624d12aa1?w=600&auto=format&fit=crop&q=80',
    },
    {
      'id': '2000s',
      'title': '2000s Nostalgia',
      'subtitle': 'College romance & melodic millenium anthems',
      'icon': Icons.album_rounded,
      'color': const Color(0xFF10B981),
      'image': 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=600&auto=format&fit=crop&q=80',
    },
  ];

  // Sonic Time Machine - Eras & Decades Jukebox
  final List<Map<String, dynamic>> _eras = [
    {
      'id': '90s',
      'label': '1990s',
      'title': 'Golden Cassette',
      'badge': '📼 CASSETTE TAPE',
      'subtitle': 'Kumar Sanu, Alka Yagnik, Udit Narayan & 90s Romance',
      'color': const Color(0xFFF59E0B),
      'query': '90s evergreen bollywood hits kumar sanu alka yagnik udit',
      'icon': Icons.album_outlined,
      'quote': 'Side A • Auto Reverse',
    },
    {
      'id': '2000s',
      'label': '2000s',
      'title': 'Holographic CD',
      'badge': '💿 CD WALKMAN',
      'subtitle': 'Emraan Hashmi classics, KK, Mohit Chauhan & Atif Aslam',
      'color': const Color(0xFF06B6D4),
      'query': '2000s bollywood hits kk atif aslam mohit chauhan emraan hashmi',
      'icon': Icons.disc_full_rounded,
      'quote': 'Laser Read • Anti-Shock 45s',
    },
    {
      'id': 'retro_vinyl',
      'label': '70s-80s',
      'title': 'Classic Vinyl',
      'badge': '📻 ANALOG FM & VINYL',
      'subtitle': 'Kishore Kumar, RD Burman, Asha Bhosle & Mohammed Rafi',
      'color': const Color(0xFFEC4899),
      'query': 'kishore kumar rd burman evergreen classic hits 70s 80s',
      'icon': Icons.radio_rounded,
      'quote': '33⅓ RPM • Hi-Fi Stereo',
    },
    {
      'id': 'cyber_drill',
      'label': '2026',
      'title': 'Cyber Drill & Trap',
      'badge': '⚡ SUB-BASS DRILL',
      'subtitle': 'Hanumankind, DIVINE, Seedhe Maut & Punjabi 808s',
      'color': const Color(0xFF10B981),
      'query': 'desi hip hop drill bass hanumankind seedhe maut karan aujla',
      'icon': Icons.bolt_rounded,
      'quote': 'High Voltage • 140 BPM',
    },
    {
      'id': 'indie_midnight',
      'label': 'Midnight',
      'title': 'Acoustic Chai Lounge',
      'badge': '☕ INDIE CASSETTE',
      'subtitle': 'Anuv Jain, Prateek Kuhad, Zaeden & Late Night Poetry',
      'color': const Color(0xFF8B5CF6),
      'query': 'Indian indie acoustic Anuv Jain Prateek Kuhad chai chill',
      'icon': Icons.nightlight_round,
      'quote': 'Warm Tape Saturation',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadChartSongs(_selectedChart);
    _loadEraSongs(0);
  }

  Future<void> _loadChartSongs(String chartId) async {
    setState(() {
      _selectedChart = chartId;
      _isLoadingChart = true;
    });

    final songs = await SaavnService.getCharts(chartId);
    if (mounted) {
      setState(() {
        _chartSongs = songs;
        _isLoadingChart = false;
      });
    }
  }

  Future<void> _loadEraSongs(int index) async {
    if (index < 0 || index >= _eras.length) return;
    setState(() {
      _selectedEraIndex = index;
      _isLoadingEra = true;
    });

    final query = _eras[index]['query'] as String;
    try {
      final songs = await SaavnService.search(query, limit: 8);
      if (mounted) {
        setState(() {
          _eraSongs = songs;
          _isLoadingEra = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingEra = false);
    }
  }

  void _playEntireEra() {
    if (_eraSongs.isNotEmpty) {
      AudioPlayerService.instance.playSong(_eraSongs.first, contextQueue: _eraSongs, indexInQueue: 0);
    }
  }

  void _playAll() {
    if (_chartSongs.isNotEmpty) {
      AudioPlayerService.instance.playSong(_chartSongs.first, contextQueue: _chartSongs, indexInQueue: 0);
    }
  }

  void _shuffle() {
    if (_chartSongs.isNotEmpty) {
      final shuffled = List<Song>.from(_chartSongs)..shuffle();
      AudioPlayerService.instance.playSong(shuffled.first, contextQueue: shuffled, indexInQueue: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isReelsMode) {
      return ReelsDiscoveryView(
        initialQuery: _reelsSeedQuery,
        onBack: _closeReels,
      );
    }

    if (_selectedGenre != null) {
      return GenreDetailView(
        genre: _selectedGenre!,
        onBack: () => setState(() => _selectedGenre = null),
        onOpenAlbum: widget.onOpenAlbum,
        onOpenArtist: widget.onOpenArtist,
      );
    }

    final isMobile = MediaQuery.of(context).size.width < 650;
    final currentChartInfo = _charts.firstWhere((c) => c['id'] == _selectedChart, orElse: () => _charts.first);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Classic Minimal Header
          const Text(
            'Explore',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5),
          ),
          const SizedBox(height: 14),

          // 2. Aura Reels Doom Scroll Banner
          GestureDetector(
            onTap: () => _openReels(),
            child: Container(
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0D9488), Color(0xFF0284C7), Color(0xFF6366F1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withOpacity(0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.35),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'AURA REELS',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'DOOM SCROLL',
                                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Color(0xFF67E8F9)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Vertical infinite music feed tuned to your vibe. Tap to enter.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.85)),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 14),
                ],
              ),
            ),
          ),

          // 2. Sleek Compact Chart Pills (height: 38)
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _charts.length,
              itemBuilder: (ctx, idx) {
                final item = _charts[idx];
                final isSelected = _selectedChart == item['id'];
                final color = item['color'] as Color;

                return GestureDetector(
                  onTap: () => _loadChartSongs(item['id']),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withOpacity(0.2) : const Color(0xFF141724),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? color : Colors.white.withOpacity(0.08),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(item['icon'] as IconData, size: 15, color: isSelected ? color : Colors.white60),
                        const SizedBox(width: 6),
                        Text(
                          item['title'],
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected ? Colors.white : Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // 3. Selected Chart Tracks Header + Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentChartInfo['title'],
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                    Text(
                      '${_chartSongs.length} Tracks',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF71717A)),
                    ),
                  ],
                ),
              ),
              if (_chartSongs.isNotEmpty) ...[
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF06B6D4)),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 20),
                  ),
                  tooltip: 'Play All',
                  onPressed: _playAll,
                ),
                IconButton(
                  icon: const Icon(Icons.shuffle_rounded, color: Colors.white70, size: 20),
                  tooltip: 'Shuffle',
                  onPressed: _shuffle,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // 4. Chart Songs List
          if (_isLoadingChart)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: Color(0xFF06B6D4)),
              ),
            )
          else if (_chartSongs.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Text('No tracks available for this chart', style: TextStyle(color: Colors.white.withOpacity(0.5))),
              ),
            )
          else
            ListenableBuilder(
              listenable: AudioPlayerService.instance,
              builder: (context, _) {
                final player = AudioPlayerService.instance;
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _chartSongs.length,
                  itemBuilder: (context, idx) {
                    final song = _chartSongs[idx];
                    final isCurrent = player.currentSong?.id == song.id;
                    final isPlaying = isCurrent && player.isPlaying;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: isCurrent ? const Color(0xFF06B6D4).withOpacity(0.12) : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: isCurrent
                            ? Border.all(color: const Color(0xFF06B6D4).withOpacity(0.4))
                            : null,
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
                                        color: const Color(0xFF06B6D4),
                                      )
                                    : Text(
                                        '${idx + 1}',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.4),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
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
                          AudioPlayerService.instance.playSong(song, contextQueue: _chartSongs, indexInQueue: idx);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          // 4. Sonic Time Machine • Retro Jukebox (Placed Below Charts)
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.radio_rounded, color: Color(0xFFF59E0B), size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sonic Time Machine',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.3),
                      ),
                      Text(
                        'Decade Jukebox & Era Vault',
                        style: TextStyle(fontSize: 11, color: Colors.white54, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  final currentEra = _eras[_selectedEraIndex];
                  _openReels(seedQuery: currentEra['query']);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06B6D4).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF06B6D4).withOpacity(0.35)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, size: 13, color: Color(0xFF06B6D4)),
                      SizedBox(width: 4),
                      Text(
                        'Spin in Reels',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF06B6D4)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Horizontal Era Selector Pills
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _eras.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final era = _eras[idx];
                final isSelected = _selectedEraIndex == idx;
                final color = era['color'] as Color;

                return GestureDetector(
                  onTap: () => _loadEraSongs(idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withOpacity(0.2) : const Color(0xFF13151F),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? color : Colors.white.withOpacity(0.08),
                        width: isSelected ? 1.5 : 1.0,
                      ),
                      boxShadow: isSelected
                          ? [BoxShadow(color: color.withOpacity(0.25), blurRadius: 10, spreadRadius: 1)]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          era['icon'] as IconData,
                          size: 15,
                          color: isSelected ? color : Colors.white60,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          era['label'],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                            color: isSelected ? Colors.white : Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // Interactive Era Vault Jukebox Card
          Builder(
            builder: (context) {
              final activeEra = _eras[_selectedEraIndex];
              final eraColor = activeEra['color'] as Color;

              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [
                      eraColor.withOpacity(0.18),
                      const Color(0xFF0D0F18),
                      const Color(0xFF070709),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: eraColor.withOpacity(0.35)),
                  boxShadow: [
                    BoxShadow(color: eraColor.withOpacity(0.1), blurRadius: 20, spreadRadius: 2),
                  ],
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Deck Header
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: eraColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: eraColor.withOpacity(0.4)),
                          ),
                          child: Icon(activeEra['icon'] as IconData, color: eraColor, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: eraColor.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      activeEra['badge'],
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: eraColor,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    activeEra['quote'],
                                    style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.45)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                activeEra['title'],
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                activeEra['subtitle'],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.65)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Quick Actions Row
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 20),
                            label: const Text(
                              'Play Jukebox Radio',
                              style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: eraColor,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            onPressed: _playEntireEra,
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
                          label: const Text(
                            'Reels',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withOpacity(0.1),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: Colors.white.withOpacity(0.12)),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () => _openReels(seedQuery: activeEra['query']),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Tracklist inside Deck
                    if (_isLoadingEra)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.2, color: Color(0xFF06B6D4)),
                          ),
                        ),
                      )
                    else if (_eraSongs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'No vault tracks loaded',
                            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
                          ),
                        ),
                      )
                    else
                      ListenableBuilder(
                        listenable: AudioPlayerService.instance,
                        builder: (context, _) {
                          final player = AudioPlayerService.instance;
                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: min(_eraSongs.length, 5),
                            separatorBuilder: (_, __) => Divider(color: Colors.white.withOpacity(0.06), height: 1),
                            itemBuilder: (context, trackIdx) {
                              final song = _eraSongs[trackIdx];
                              final isCurrentPlaying = player.currentSong?.id == song.id;

                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: AuraImage(
                                        image: song.image,
                                        width: 44,
                                        height: 44,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    if (isCurrentPlaying)
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Center(
                                          child: AuraEqualizerBars(color: Color(0xFF06B6D4), size: 16),
                                        ),
                                      ),
                                  ],
                                ),
                                title: Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: isCurrentPlaying ? const Color(0xFF06B6D4) : Colors.white,
                                  ),
                                ),
                                subtitle: Text(
                                  song.artistDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withOpacity(0.55),
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      song.durationFormatted,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.4),
                                        fontSize: 11,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.more_vert_rounded, color: Colors.white70, size: 18),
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
                                  AudioPlayerService.instance.playSong(
                                    song,
                                    contextQueue: _eraSongs,
                                    indexInQueue: trackIdx,
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 36),
        ],
      ),
    );
  }
}
