// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - The Fun Zone (Desi Lifestyle Moods matching TabFunZone.jsx)

import 'package:flutter/material.dart';
import '../../models/station_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';

class FunZoneView extends StatefulWidget {
  const FunZoneView({super.key});

  @override
  State<FunZoneView> createState() => _FunZoneViewState();
}

class _FunZoneViewState extends State<FunZoneView> {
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
            padding: EdgeInsets.all(isMobile ? 16 : 26),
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
                    color: const Color(0x33EAB308),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x66EAB308)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.headphones_rounded, size: 13, color: Color(0xFFEAB308)),
                      SizedBox(width: 5),
                      Text(
                        'Curated Desi Lifestyle Moods',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFEAB308)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'The Fun Zone',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Handcrafted mood capsules capturing iconic Indian cultural atmospheres. One click instantly resets your queue and activates an infinite contextual vibe stream.',
                  style: TextStyle(fontSize: 12, color: Color(0xFFA1A1AA)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 4 Iconic Station Cards
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: StationCatalog.stations.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isMobile ? 1 : 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              mainAxisExtent: isMobile ? 160 : 220,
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
