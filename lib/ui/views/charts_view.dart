// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Trending Charts View matching AuraMusic TabCharts.jsx

import 'package:flutter/material.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_image.dart';

class ChartsView extends StatefulWidget {
  const ChartsView({super.key});

  @override
  State<ChartsView> createState() => _ChartsViewState();
}

class _ChartsViewState extends State<ChartsView> {
  String _selectedCategory = 'weekly';

  final List<Map<String, String>> _categories = [
    {'id': 'weekly', 'label': '🔥 Weekly Superhits Top 50'},
    {'id': 'monthly', 'label': '💖 Monthly Top Streamed'},
    {'id': 'trending', 'label': '⚡ Trending Today'},
    {'id': 'searched', 'label': '🔍 Most Searched Songs'},
    {'id': 'nostalgia', 'label': '90s Melodies Top 50'},
    {'id': '2000s', 'label': '2000s Hits Top 50'},
  ];

  List<Song> _charts = [];
  bool _isLoading = true;
  String? _justAddedId;

  @override
  void initState() {
    super.initState();
    _fetchChart('weekly');
  }

  Future<void> _fetchChart(String catId) async {
    setState(() {
      _selectedCategory = catId;
      _isLoading = true;
    });

    final songs = await SaavnService.getCharts(catId);
    if (mounted) {
      setState(() {
        _charts = songs;
        _isLoading = false;
      });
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
    final isMobile = MediaQuery.of(context).size.width < 700;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 36,
        vertical: isMobile ? 16 : 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Container(
            padding: EdgeInsets.all(isMobile ? 18 : 26),
            decoration: BoxDecoration(
              color: const Color(0xFF10121C).withOpacity(0.85),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.10)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0x33F59E0B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x66F59E0B)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department_rounded, size: 13, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 5),
                      Text(
                        _charts.isNotEmpty
                            ? 'Official Leaderboard • ${_charts.length} Tracks Loaded'
                            : 'Official Leaderboard • Ranked by Real Streams',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFF59E0B)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Top 50 Streaming Charts',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Real-time popularity leaderboard across millions of active listeners. High-bitrate 320kbps streams verified.',
                  style: TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
                ),
                if (_charts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => AudioPlayerService.instance.playSong(_charts.first, contextQueue: _charts, indexInQueue: 0),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 6,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text(
                      'Play Complete Chart',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Category Pills Switcher
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((cat) {
                final isChosen = _selectedCategory == cat['id'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat['label']!),
                    selected: isChosen,
                    selectedColor: const Color(0x3322D3EE),
                    backgroundColor: const Color(0xFF141724),
                    side: BorderSide(color: isChosen ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.08)),
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isChosen ? FontWeight.w800 : FontWeight.w500,
                      color: isChosen ? const Color(0xFF22D3EE) : const Color(0xFFA1A1AA),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    onSelected: (_) => _fetchChart(cat['id']!),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),

          // Chart Listing
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(50),
                child: Column(
                  children: [
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFFF59E0B)),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Compiling real-time streams leaderboard...',
                      style: TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFFA1A1AA)),
                    ),
                  ],
                ),
              ),
            )
          else if (_charts.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(60),
                child: Column(
                  children: [
                    const Icon(Icons.leaderboard_outlined, size: 48, color: Color(0xFF71717A)),
                    const SizedBox(height: 16),
                    const Text(
                      'Chart Data Temporarily Unavailable',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Could not reach the live streaming catalog server.',
                      style: TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: () => _fetchChart(_selectedCategory),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Retry Fetching Chart', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _charts.length,
              itemBuilder: (context, idx) {
                final song = _charts[idx];
                final isCurrent = AudioPlayerService.instance.currentSong?.id == song.id;
                final isAdded = _justAddedId == song.id;

                return _ChartRow(
                  rank: idx + 1,
                  song: song,
                  isCurrent: isCurrent,
                  isJustAdded: isAdded,
                  onPlay: () => AudioPlayerService.instance.playSong(song, contextQueue: _charts, indexInQueue: idx),
                  onAddToQueue: () => _handleAddToQueue(song),
                );
              },
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _ChartRow extends StatefulWidget {
  final int rank;
  final Song song;
  final bool isCurrent;
  final bool isJustAdded;
  final VoidCallback onPlay;
  final VoidCallback onAddToQueue;

  const _ChartRow({
    required this.rank,
    required this.song,
    required this.isCurrent,
    required this.isJustAdded,
    required this.onPlay,
    required this.onAddToQueue,
  });

  @override
  State<_ChartRow> createState() => _ChartRowState();
}

class _ChartRowState extends State<_ChartRow> {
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
            // Rank badge / Playing indicator
            SizedBox(
              width: 34,
              child: widget.isCurrent
                  ? const Center(
                      child: Icon(Icons.equalizer_rounded, color: Color(0xFF22D3EE), size: 19),
                    )
                  : widget.rank == 1
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0x33F59E0B),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFF59E0B), width: 1),
                          ),
                          child: const Text(
                            '#1',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        )
                      : widget.rank == 2
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.white.withOpacity(0.4), width: 1),
                              ),
                              child: const Text(
                                '#2',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'monospace',
                                  color: Colors.white,
                                ),
                              ),
                            )
                          : widget.rank == 3
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0x33CD7F32),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFCD7F32), width: 1),
                                  ),
                                  child: const Text(
                                    '#3',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      fontFamily: 'monospace',
                                      color: Color(0xFFCD7F32),
                                    ),
                                  ),
                                )
                              : Text(
                                  '#${widget.rank}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'monospace',
                                    color: _isHovered ? const Color(0xFFF59E0B) : const Color(0xFF71717A),
                                  ),
                                ),
            ),
            const SizedBox(width: 8),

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

            if (widget.song.playCount != null) ...[
              Text(
                '${int.tryParse(widget.song.playCount!)?.toString() ?? widget.song.playCount} plays',
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF71717A)),
              ),
              const SizedBox(width: 16),
            ],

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
