// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Vibe Filter View matching AuraMusic TabSmartFilter.jsx

import 'package:flutter/material.dart';
import '../../models/song_model.dart';
import '../../models/station_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_image.dart';

class VibeView extends StatefulWidget {
  const VibeView({super.key});

  @override
  State<VibeView> createState() => _VibeViewState();
}

class _VibeViewState extends State<VibeView> {
  String _selectedLanguage = 'any';
  String _selectedEra = 'any';
  String _selectedMood = 'any';
  String _selectedGenre = 'any';
  String _selectedArtistSetup = 'any';

  final List<Map<String, String>> _languages = [
    {'value': 'any', 'label': 'All Languages (Any)'},
    {'value': 'hindi', 'label': 'Hindi'},
    {'value': 'punjabi', 'label': 'Punjabi'},
    {'value': 'english', 'label': 'English'},
    {'value': 'bhojpuri', 'label': 'Bhojpuri'},
    {'value': 'marathi', 'label': 'Marathi'},
    {'value': 'bengali', 'label': 'Bengali'},
  ];

  final List<Map<String, String>> _eras = [
    {'value': 'any', 'label': 'All Eras (Any Decade)'},
    {'value': '90s', 'label': '90s Golden Era'},
    {'value': '2000s', 'label': '2000s Nostalgia'},
    {'value': '2010s', 'label': '2010s Superhits'},
    {'value': 'recent', 'label': 'Recent 2020s'},
  ];

  final List<Map<String, String>> _moods = [
    {'value': 'any', 'label': 'All Moods (Any Vibe)'},
    {'value': 'chill', 'label': 'Chill & Relax'},
    {'value': 'latenight', 'label': 'Late Night'},
    {'value': 'workout', 'label': 'High Energy / Workout'},
    {'value': 'melancholic', 'label': 'Melancholic / Sad'},
    {'value': 'focus', 'label': 'Deep Focus'},
    {'value': 'party', 'label': 'Party / Dance'},
  ];

  final List<Map<String, String>> _genres = [
    {'value': 'any', 'label': 'All Genres (Any Style)'},
    {'value': 'hiphop', 'label': 'Desi Hip-Hop & Rap'},
    {'value': 'lofi', 'label': 'Lo-Fi Chillhop'},
    {'value': 'retropop', 'label': 'Retro Pop'},
    {'value': 'ghazal', 'label': 'Ghazal & Sufi'},
    {'value': 'acoustic', 'label': 'Acoustic Guitar'},
    {'value': 'edm', 'label': 'EDM / Dance'},
  ];

  final List<Map<String, String>> _artistSetups = [
    {'value': 'any', 'label': 'Any Artist Setup'},
    {'value': 'solo_male', 'label': 'Solo Male Singer'},
    {'value': 'solo_female', 'label': 'Solo Female Singer'},
    {'value': 'duet', 'label': 'Duet Collaboration'},
    {'value': 'instrumental', 'label': 'Pure Instrumental'},
  ];

  List<Song> _results = [];
  bool _isLoading = false;
  String? _justAddedId;
  String? _activeStationId;
  String? _loadingStationId;

  Future<void> _startStation(FunStation station) async {
    setState(() {
      _loadingStationId = station.id;
    });

    final songs = await SaavnService.getStationSongs(station);
    if (mounted) {
      setState(() {
        _loadingStationId = null;
        _activeStationId = station.id;
      });
    }

    if (songs.isNotEmpty) {
      AudioPlayerService.instance.playSong(songs.first, contextQueue: songs, indexInQueue: 0);
    }
  }

  @override
  void initState() {
    super.initState();
    _generateSession(autoplay: false);
  }

  Future<void> _generateSession({bool autoplay = true}) async {
    setState(() => _isLoading = true);
    final songs = await SaavnService.generateSmartVibe(
      language: _selectedLanguage,
      era: _selectedEra,
      mood: _selectedMood,
      genre: _selectedGenre,
      artistSetup: _selectedArtistSetup,
    );
    if (mounted) {
      setState(() {
        _results = songs;
        _isLoading = false;
      });
    }
    if (autoplay && songs.isNotEmpty) {
      AudioPlayerService.instance.playSong(songs.first, contextQueue: songs, indexInQueue: 0);
    }
  }

  void _randomizeSeeds() {
    setState(() {
      _selectedLanguage = (_languages..shuffle()).first['value']!;
      _selectedEra = (_eras..shuffle()).first['value']!;
      _selectedMood = (_moods..shuffle()).first['value']!;
      _selectedGenre = (_genres..shuffle()).first['value']!;
    });
    _generateSession(autoplay: true);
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
          // Header Banner
          Container(
            padding: EdgeInsets.all(isMobile ? 16 : 26),
            decoration: BoxDecoration(
              color: const Color(0xFF10121C).withOpacity(0.85),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.10)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isMobile) ...[
                  const Text(
                    'Vibe Stream',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _randomizeSeeds,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.white.withOpacity(0.2)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.casino_rounded, size: 18, color: Color(0xFF22D3EE)),
                      label: const Text('Shuffle Seeds', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Vibe Stream',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      OutlinedButton.icon(
                        onPressed: _randomizeSeeds,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withOpacity(0.2)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        icon: const Icon(Icons.casino_rounded, size: 18, color: Color(0xFF22D3EE)),
                        label: const Text('Shuffle Seeds', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),

                // 5 Dropdowns Matrix
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildDropdown('Language', _selectedLanguage, _languages, (v) => setState(() => _selectedLanguage = v!), isMobile),
                    _buildDropdown('Decade / Era', _selectedEra, _eras, (v) => setState(() => _selectedEra = v!), isMobile),
                    _buildDropdown('Mood', _selectedMood, _moods, (v) => setState(() => _selectedMood = v!), isMobile),
                    _buildDropdown('Genre', _selectedGenre, _genres, (v) => setState(() => _selectedGenre = v!), isMobile),
                    _buildDropdown('Artist Setup', _selectedArtistSetup, _artistSetups, (v) => setState(() => _selectedArtistSetup = v!), isMobile),
                  ],
                ),
                const SizedBox(height: 20),

                // Action Buttons
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : () => _generateSession(autoplay: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22D3EE),
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 18 : 24, vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                      ),
                      icon: _isLoading
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                          : const Icon(Icons.play_arrow_rounded, size: 20),
                      label: const Text(
                        'Play Session',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isLoading ? null : () => _generateSession(autoplay: false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.white.withOpacity(0.20)),
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 18, vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Regenerate', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Generated Result List
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Column(
                  children: [
                    CircularProgressIndicator(color: Color(0xFF22D3EE)),
                    SizedBox(height: 14),
                    Text('Loading tracks...', style: TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFFA1A1AA))),
                  ],
                ),
              ),
            )
          else if (_results.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Vibe Stream: ${_results.length} Tracks',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => AudioPlayerService.instance.playSong(_results.first, contextQueue: _results, indexInQueue: 0),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.08),
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withOpacity(0.12)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 16),
                  label: const Text('Play All', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _results.length,
              itemBuilder: (context, idx) {
                final song = _results[idx];
                final isCurrent = AudioPlayerService.instance.currentSong?.id == song.id;
                final isJustAdded = _justAddedId == song.id;

                return _VibeSongRow(
                  song: song,
                  index: idx + 1,
                  isCurrent: isCurrent,
                  isJustAdded: isJustAdded,
                  onPlay: () => AudioPlayerService.instance.playSong(song, contextQueue: _results, indexInQueue: idx),
                  onAddToQueue: () {
                    AudioPlayerService.instance.addToQueue(song);
                    setState(() => _justAddedId = song.id);
                    Future.delayed(const Duration(milliseconds: 1500), () {
                      if (mounted) setState(() => _justAddedId = null);
                    });
                  },
                );
              },
            ),
          ],
          const SizedBox(height: 32),

          // -------------------------------------------------------------- //
          // LIFESTYLE MOOD STATIONS (MERGED FUN ZONE)
          // -------------------------------------------------------------- //
          const Row(
            children: [
              Icon(Icons.headphones_rounded, size: 18, color: Color(0xFFEAB308)),
              SizedBox(width: 8),
              Text(
                'Lifestyle Mood Stations',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 4 Iconic Station Cards
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: StationCatalog.stations.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isMobile ? 1 : 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: isMobile ? 160 : 200,
            ),
            itemBuilder: (context, idx) {
              final station = StationCatalog.stations[idx];
              final isCurrentActive = _activeStationId == station.id;
              final isLoading = _loadingStationId == station.id;

              return _LifestyleStationCard(
                station: station,
                isActive: isCurrentActive,
                isLoading: isLoading,
                onTap: () => _startStation(station),
              );
            },
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildDropdown(
    String title,
    String currentValue,
    List<Map<String, String>> items,
    ValueChanged<String?> onChanged, [
    bool isMobile = false,
  ]) {
    return Container(
      width: isMobile ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF181824),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF71717A), letterSpacing: 0.5),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: currentValue,
              isExpanded: isMobile,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFFA1A1AA), size: 18),
              dropdownColor: const Color(0xFF181824),
              isDense: true,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
              onChanged: onChanged,
              items: items.map((it) {
                return DropdownMenuItem<String>(
                  value: it['value']!,
                  child: Text(it['label']!),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _VibeSongRow extends StatefulWidget {
  final Song song;
  final int index;
  final bool isCurrent;
  final bool isJustAdded;
  final VoidCallback onPlay;
  final VoidCallback onAddToQueue;

  const _VibeSongRow({
    required this.song,
    required this.index,
    required this.isCurrent,
    required this.isJustAdded,
    required this.onPlay,
    required this.onAddToQueue,
  });

  @override
  State<_VibeSongRow> createState() => _VibeSongRowState();
}

class _VibeSongRowState extends State<_VibeSongRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color bg = const Color(0xFF10121C).withOpacity(0.65);
    Color borderColor = Colors.white.withOpacity(0.06);

    if (widget.isCurrent) {
      bg = const Color(0xFF06B6D4).withOpacity(0.12);
      borderColor = const Color(0xFF22D3EE).withOpacity(0.45);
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
              width: 42,
              height: 42,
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
            const SizedBox(width: 14),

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
                  color: widget.isCurrent ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.12),
                ),
                child: Icon(
                  widget.isCurrent ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 18,
                  color: widget.isCurrent ? Colors.black : Colors.white,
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

class _LifestyleStationCard extends StatefulWidget {
  final FunStation station;
  final bool isActive;
  final bool isLoading;
  final VoidCallback onTap;

  const _LifestyleStationCard({
    required this.station,
    required this.isActive,
    required this.isLoading,
    required this.onTap,
  });

  @override
  State<_LifestyleStationCard> createState() => _LifestyleStationCardState();
}

class _LifestyleStationCardState extends State<_LifestyleStationCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final st = widget.station;

    Color borderColor = Colors.white.withOpacity(0.10);
    List<BoxShadow> shadows = [];

    if (widget.isActive) {
      borderColor = st.accentColor.withOpacity(0.7);
      shadows = [
        BoxShadow(color: st.accentColor.withOpacity(0.25), blurRadius: 20, offset: const Offset(0, 4)),
      ];
    } else if (_isHovered) {
      borderColor = Colors.white.withOpacity(0.25);
      shadows = [
        BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 6)),
      ];
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: const Color(0xFF0F111A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: widget.isActive ? 2 : 1),
            boxShadow: shadows,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Ambient backdrop
              Positioned.fill(
                child: Image.network(
                  st.coverImage,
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
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                    ),
                  ),
                ),
              ),

              // Content
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top: Accent Icon Box + Active Indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: st.accentColor.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: st.accentColor.withOpacity(0.40)),
                          ),
                          child: Icon(st.icon, size: 22, color: st.accentColor),
                        ),
                        if (widget.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: st.accentColor.withOpacity(0.20),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: st.accentColor),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(shape: BoxShape.circle, color: st.accentColor),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'ACTIVE VIBE',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: st.accentColor, letterSpacing: 0.5),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),

                    // Bottom: Title, Subtitle, Tagline, Play Button
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                st.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                st.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFFD4D4D8)),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                st.tagline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFFA1A1AA)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Play / Spinner Button
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.isActive ? st.accentColor : Colors.white,
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2)),
                            ],
                          ),
                          child: widget.isLoading
                              ? Center(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: widget.isActive ? Colors.white : Colors.black),
                                  ),
                                )
                              : Icon(
                                  Icons.play_arrow_rounded,
                                  size: 24,
                                  color: widget.isActive ? Colors.white : Colors.black,
                                ),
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
