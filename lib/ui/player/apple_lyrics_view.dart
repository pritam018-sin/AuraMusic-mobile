// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music High-Fidelity Synced Lyrics Engine

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/lyric_line_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../widgets/aura_image.dart';
import '../widgets/aura_loader.dart';

class AppleLyricsView extends StatefulWidget {
  final Song song;
  final VoidCallback? onClose;

  const AppleLyricsView({super.key, required this.song, this.onClose});

  @override
  State<AppleLyricsView> createState() => _AppleLyricsViewState();
}

class _AppleLyricsViewState extends State<AppleLyricsView> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final Map<int, GlobalKey> _itemKeys = {};
  List<LyricLine> _lines = [];
  bool _isLoading = true;
  int _activeIndex = -1;
  bool _userIsScrolling = false;

  @override
  void initState() {
    super.initState();
    _fetchLyrics();
  }

  @override
  void didUpdateWidget(covariant AppleLyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id) {
      _fetchLyrics();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchLyrics() async {
    setState(() {
      _isLoading = true;
      _activeIndex = -1;
      _itemKeys.clear();
    });

    final raw = await SaavnService.getLyrics(
      widget.song.id,
      title: widget.song.title,
      artist: widget.song.primaryArtist,
      album: widget.song.album,
      duration: widget.song.duration,
    );
    if (!mounted) return;

    final dur = AudioPlayerService.instance.duration;
    final lines = LyricLine.parse(raw, dur.inSeconds > 0 ? dur : Duration(seconds: widget.song.duration));

    setState(() {
      _lines = lines;
      _isLoading = false;
    });
  }

  void _scrollToActive(int index) {
    if (_userIsScrolling || !_scrollController.hasClients || index < 0 || index >= _lines.length) return;

    final itemCtx = _itemKeys[index]?.currentContext;
    final viewportCtx = _viewportKey.currentContext;

    if (itemCtx != null && viewportCtx != null) {
      try {
        final RenderBox itemBox = itemCtx.findRenderObject() as RenderBox;
        final RenderBox viewportBox = viewportCtx.findRenderObject() as RenderBox;
        final offset = itemBox.localToGlobal(Offset.zero, ancestor: viewportBox);

        final currentCenterY = offset.dy + (itemBox.size.height / 2);
        final targetCenterY = viewportBox.size.height / 2;
        final delta = currentCenterY - targetCenterY;

        final targetOffset = (_scrollController.offset + delta).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );

        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
        return;
      } catch (_) {}
    }

    // Fallback if measurement not yet laid out
    final estOffset = (index * 68.0).clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      estOffset,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AudioPlayerService.instance,
      builder: (context, _) {
        final pos = AudioPlayerService.instance.position;

        // Calculate active lyric line
        int foundIndex = -1;
        for (int i = 0; i < _lines.length; i++) {
          if (pos >= _lines[i].timestamp) {
            if (i == _lines.length - 1 || pos < _lines[i + 1].timestamp) {
              foundIndex = i;
              break;
            }
          }
        }

        if (foundIndex != _activeIndex) {
          _activeIndex = foundIndex;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToActive(_activeIndex);
          });
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            // Dynamic Ambient Blurred Artwork Glow
            AuraImage(
              image: widget.song.image,
              fit: BoxFit.cover,
            ),
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(
                color: Colors.black.withOpacity(0.78),
              ),
            ),

            // Ambient Breathing Gradient Mesh Orbs
            Positioned(
              top: -60,
              left: -40,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFF43F5E).withOpacity(0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 120,
              right: -60,
              child: Container(
                width: 380,
                height: 380,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF06B6D4).withOpacity(0.20),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Content Area
            SafeArea(
              child: Column(
                children: [
                  // Top Mini-Header with Close button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF06B6D4),
                                boxShadow: [
                                  BoxShadow(color: Color(0xFF06B6D4), blurRadius: 8, spreadRadius: 2),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'SYNCED LYRICS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.0,
                                color: Color(0xFFCBD5E1),
                              ),
                            ),
                          ],
                        ),
                        if (widget.onClose != null)
                          IconButton(
                            icon: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                            ),
                            onPressed: widget.onClose,
                          ),
                      ],
                    ),
                  ),

                  // Lyrics List
                  Expanded(
                    child: _isLoading
                        ? const Center(
                            child: AuraLoader(size: 48, label: 'Syncing lyrics...'),
                          )
                        : _lines.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.music_off_rounded, size: 48, color: Colors.white.withOpacity(0.3)),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Lyrics not available for this track',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final viewportHeight = constraints.maxHeight;
                                  final verticalPad = viewportHeight * 0.44;

                                  return ShaderMask(
                                    shaderCallback: (Rect bounds) {
                                      return const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.white,
                                          Colors.white,
                                          Colors.transparent,
                                        ],
                                        stops: [0.0, 0.12, 0.88, 1.0],
                                      ).createShader(bounds);
                                    },
                                    blendMode: BlendMode.dstIn,
                                    child: NotificationListener<ScrollNotification>(
                                      onNotification: (notification) {
                                        if (notification is ScrollStartNotification && notification.dragDetails != null) {
                                          _userIsScrolling = true;
                                        } else if (notification is ScrollEndNotification) {
                                          Future.delayed(const Duration(milliseconds: 2500), () {
                                            if (mounted) {
                                              _userIsScrolling = false;
                                              _scrollToActive(_activeIndex);
                                            }
                                          });
                                        }
                                        return false;
                                      },
                                      child: ListView.builder(
                                        key: _viewportKey,
                                        controller: _scrollController,
                                        physics: const BouncingScrollPhysics(),
                                        padding: EdgeInsets.fromLTRB(28, verticalPad, 28, verticalPad),
                                        itemCount: _lines.length,
                                        itemBuilder: (context, index) {
                                          final line = _lines[index];
                                          final isActive = index == _activeIndex;
                                          final isNear = (index - _activeIndex).abs() <= 2;
                                          final itemKey = _itemKeys.putIfAbsent(index, () => GlobalKey());

                                          return GestureDetector(
                                            key: itemKey,
                                            onTap: () {
                                              _userIsScrolling = false;
                                              AudioPlayerService.instance.seek(line.timestamp);
                                              _scrollToActive(index);
                                            },
                                            child: AnimatedContainer(
                                              duration: const Duration(milliseconds: 300),
                                              curve: Curves.easeOut,
                                              margin: const EdgeInsets.symmetric(vertical: 10),
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              transform: isActive
                                                  ? (Matrix4.identity()..scale(1.04))
                                                  : Matrix4.identity(),
                                              child: Text(
                                                line.text,
                                                style: TextStyle(
                                                  fontSize: isActive ? 24 : 19,
                                                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                                                  height: 1.35,
                                                  color: isActive
                                                      ? Colors.white
                                                      : isNear
                                                          ? Colors.white.withOpacity(0.45)
                                                          : Colors.white.withOpacity(0.22),
                                                  shadows: isActive
                                                      ? [
                                                          BoxShadow(
                                                            color: Colors.white.withOpacity(0.5),
                                                            blurRadius: 20,
                                                          ),
                                                        ]
                                                      : null,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
