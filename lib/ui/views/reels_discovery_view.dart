// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Instagram / TikTok Styled "Reels Mode" (Doom-Scrolling Music Discovery Feed)

import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/lyric_line_model.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../../services/storage_service.dart';
import '../player/apple_lyrics_view.dart';
import '../player/apple_track_menu.dart';
import '../widgets/aura_equalizer.dart';
import '../widgets/aura_image.dart';
import '../widgets/aura_toast.dart';

class ReelsDiscoveryView extends StatefulWidget {
  final VoidCallback onBack;
  final String? initialQuery;

  const ReelsDiscoveryView({super.key, required this.onBack, this.initialQuery});

  @override
  State<ReelsDiscoveryView> createState() => _ReelsDiscoveryViewState();
}

class _ReelsDiscoveryViewState extends State<ReelsDiscoveryView> with TickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _vinylAnimCtrl;
  late final AnimationController _lyricsAnimCtrl;
  late final Animation<Offset> _lyricsSlideAnim;
  late final Animation<double> _lyricsFadeAnim;

  List<Song> _reelSongs = [];
  int _activeReelIndex = 0;
  bool _isLoading = true;
  Timer? _settleDebounce;

  // Instagram Dwell-Time & Progressive Skip/Ignore Engine
  StreamSubscription<Song>? _trackCompletedSub;
  DateTime _reelStartTime = DateTime.now();
  int _swipeCount = 0;
  int _sameArtistSkips = 0;
  int _sameLanguageSkips = 0;
  String _lastSkippedArtist = '';
  String _lastSkippedLanguage = '';
  final Set<String> _bannedArtists = {};
  final Set<String> _bannedLanguages = {};

  // Floating Synced Lyrics Mode
  bool _showLyricsInPage = false;

  // Double-tap heart burst animation
  bool _showHeartBurst = false;
  Offset _heartBurstPos = Offset.zero;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _reelStartTime = DateTime.now();

    // Smooth spinning vinyl animation (20 seconds per rotation)
    _vinylAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // Smooth Swipe-Up / Slide-Up Lyrics Animation
    _lyricsAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _lyricsSlideAnim = Tween<Offset>(
      begin: const Offset(0.0, 0.40),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _lyricsAnimCtrl,
      curve: Curves.easeOutCubic,
    ));
    _lyricsFadeAnim = CurvedAnimation(
      parent: _lyricsAnimCtrl,
      curve: Curves.easeInOut,
    );

    // Background & Screen-Off auto-advance:
    // When track completes, slide seamlessly to next reel without stalling!
    _trackCompletedSub = AudioPlayerService.instance.onTrackCompletedStream.listen((_) {
      if (mounted && _reelSongs.isNotEmpty && _activeReelIndex < _reelSongs.length - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeInOut,
        );
      }
    });

    _loadInitialReelsFeed();
  }

  void _toggleLyrics(bool open) {
    if (open == _showLyricsInPage) return;
    HapticFeedback.lightImpact();
    setState(() {
      _showLyricsInPage = open;
    });
    if (open) {
      _lyricsAnimCtrl.forward();
    } else {
      _lyricsAnimCtrl.reverse();
    }
  }

  @override
  void dispose() {
    _trackCompletedSub?.cancel();
    _settleDebounce?.cancel();
    _lyricsAnimCtrl.dispose();
    _vinylAnimCtrl.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialReelsFeed() async {
    setState(() => _isLoading = true);

    try {
      final algoSettings = StorageService.getReelsAlgoSettings();
      String seedQuery = widget.initialQuery ?? '';

      List<Song> initialBatch = [];

      if (seedQuery.isNotEmpty) {
        final searched = await SaavnService.search(seedQuery, limit: 18);
        initialBatch.addAll(searched);
      } else {
        // Multi-genre interleaved feed: guarantees diverse languages and artists from song 1!
        final results = await Future.wait([
          SaavnService.getCharts('trending'),
          SaavnService.getCharts('weekly'),
          SaavnService.search('punjabi pop viral hits karan aujla diljit', limit: 8),
          SaavnService.search('trending viral reels hindi hits bad newz stree 2', limit: 8),
          SaavnService.search('desi hip hop viral drill divine seedhe maut', limit: 8),
        ]);

        final seenIds = <String>{};
        int maxLen = results.map((l) => l.length).reduce(max);

        for (int i = 0; i < maxLen; i++) {
          for (var list in results) {
            if (i < list.length) {
              final s = list[i];
              if (!seenIds.contains(s.id)) {
                seenIds.add(s.id);
                initialBatch.add(s);
              }
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _reelSongs = initialBatch;
          _isLoading = false;
        });
        _autoplayCurrentSong();
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _autoplayCurrentSong() {
    if (_reelSongs.isEmpty) return;
    final current = _reelSongs[_activeReelIndex];
    AudioPlayerService.instance.playSong(current, contextQueue: _reelSongs, indexInQueue: _activeReelIndex);
  }

  void _onPageChanged(int index) {
    final now = DateTime.now();
    final dwellMs = now.difference(_reelStartTime).inMilliseconds;
    final prevIndex = _activeReelIndex;
    _reelStartTime = now;
    _swipeCount++;

    setState(() {
      _activeReelIndex = index;
      _showLyricsInPage = false; // Reset in-page lyrics on flip to next reel
    });
    _lyricsAnimCtrl.reset();
    _settleDebounce?.cancel();

    // Fast Skip / Ignore Detection (< 5000ms)
    if (prevIndex >= 0 && prevIndex < _reelSongs.length) {
      final prevSong = _reelSongs[prevIndex];
      if (dwellMs < 5000) {
        _handleProgressiveSkip(prevSong);
      } else if (dwellMs > 25000) {
        _handleHighDwell(prevSong);
      }
    }

    // Every 5th swipe: inject Wildcard Exploration Slot
    if (_swipeCount % 5 == 0) {
      _injectWildcardExplorationTrack();
    }

    // Settle debounce (300ms) to prevent audio clash on fast vertical scrolling
    _settleDebounce = Timer(const Duration(milliseconds: 320), () {
      if (_activeReelIndex == index && index < _reelSongs.length) {
        final current = _reelSongs[index];
        AudioPlayerService.instance.playSong(current, contextQueue: _reelSongs, indexInQueue: index);
      }
    });

    // Infinite Doom-Scroll Auto Feed Refill
    if (index >= _reelSongs.length - 4) {
      _fetchMorePersonalizedReels();
    }
  }

  void _handleProgressiveSkip(Song song) {
    final artist = song.primaryArtist.toLowerCase().trim();
    final lang = song.language.toLowerCase().trim();

    // 1. Artist Tracking
    if (_lastSkippedArtist == artist) {
      _sameArtistSkips++;
    } else {
      _sameArtistSkips = 1;
    }
    _lastSkippedArtist = artist;

    // 2. Language Tracking
    if (_lastSkippedLanguage == lang && lang.isNotEmpty) {
      _sameLanguageSkips++;
    } else {
      _sameLanguageSkips = 1;
    }
    _lastSkippedLanguage = lang;

    // --- STEP 1 (1-3 Skips): ARTIST BADLO ---
    // Instantly ban artist and purge ANY upcoming songs by this artist ahead in queue!
    _bannedArtists.add(artist);
    setState(() {
      final keepHead = _reelSongs.sublist(0, min(_activeReelIndex + 1, _reelSongs.length));
      final tail = _reelSongs.sublist(min(_activeReelIndex + 1, _reelSongs.length));
      final purgedTail = tail.where((s) => !_bannedArtists.contains(s.primaryArtist.toLowerCase().trim())).toList();
      _reelSongs = [...keepHead, ...purgedTail];
    });

    // --- STEP 2 (3-5 Skips): GENRE BADLO ---
    // Force-switch genre and inject contrasting tracks ahead
    if (_sameLanguageSkips >= 3 || _sameArtistSkips >= 3) {
      _triggerGenreShift(song);
    }

    // --- STEP 3 (5-10 Skips): LANGUAGE BADLO & TOTAL FEED UPDATE ---
    // If user ignores 5+ reels of this language, completely ban the language and purge!
    if (_sameLanguageSkips >= 5 || _swipeCount >= 8) {
      _triggerLanguagePurgeAndFeedUpdate(song);
    }
  }

  Future<void> _triggerGenreShift(Song skippedSong) async {
    final contrastQueries = [
      'punjabi pop viral bangers karan aujla diljit',
      'desi hip hop trap drill divine seedhe maut hanumankind',
      'indian indie chill acoustic anuv jain prateek kuhad',
      'trending bollywood dance remix hits',
    ];
    final chosen = contrastQueries[Random().nextInt(contrastQueries.length)];
    try {
      final fresh = await SaavnService.search(chosen, limit: 8);
      if (mounted && fresh.isNotEmpty) {
        setState(() {
          final keepHead = _reelSongs.sublist(0, min(_activeReelIndex + 1, _reelSongs.length));
          final tail = _reelSongs.sublist(min(_activeReelIndex + 1, _reelSongs.length));
          final seenIds = keepHead.map((s) => s.id).toSet();
          final cleanFresh = fresh.where((s) =>
            !seenIds.contains(s.id) &&
            !_bannedArtists.contains(s.primaryArtist.toLowerCase().trim())
          ).take(4).toList();
          _reelSongs = [...keepHead, ...cleanFresh, ...tail];
        });
      }
    } catch (_) {}
  }

  Future<void> _triggerLanguagePurgeAndFeedUpdate(Song skippedSong) async {
    final lang = skippedSong.language.toLowerCase().trim();
    if (lang.isNotEmpty) {
      _bannedLanguages.add(lang);
    }
    _sameLanguageSkips = 0;
    _sameArtistSkips = 0;

    // SYNCHRONOUS IMMEDIATE PURGE: Delete ALL upcoming tracks of this language right now!
    setState(() {
      final keepHead = _reelSongs.sublist(0, min(_activeReelIndex + 1, _reelSongs.length));
      final tail = _reelSongs.sublist(min(_activeReelIndex + 1, _reelSongs.length));
      final purgedTail = tail.where((s) =>
        !_bannedLanguages.contains(s.language.toLowerCase().trim()) &&
        !_bannedArtists.contains(s.primaryArtist.toLowerCase().trim())
      ).toList();
      _reelSongs = [...keepHead, ...purgedTail];
    });

    // Fetch fresh bangers in contrasting languages (Hindi, Punjabi, English, Indie) silently in background
    try {
      final results = await Future.wait([
        SaavnService.search('top viral reels songs 2026', limit: 10),
        SaavnService.getCharts('weekly'),
      ]);
      if (mounted) {
        final List<Song> freshCandidates = [];
        final seenIds = _reelSongs.map((s) => s.id).toSet();
        for (var list in results) {
          for (var s in list) {
            if (!seenIds.contains(s.id) &&
                !_bannedLanguages.contains(s.language.toLowerCase().trim()) &&
                !_bannedArtists.contains(s.primaryArtist.toLowerCase().trim())) {
              seenIds.add(s.id);
              freshCandidates.add(s);
            }
          }
        }
        if (freshCandidates.isNotEmpty) {
          setState(() {
            final keepHead = _reelSongs.sublist(0, min(_activeReelIndex + 1, _reelSongs.length));
            final tail = _reelSongs.sublist(min(_activeReelIndex + 1, _reelSongs.length));
            _reelSongs = [...keepHead, ...freshCandidates.take(8), ...tail];
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _handleHighDwell(Song song) async {
    _sameArtistSkips = 0;
    _sameLanguageSkips = 0;
    try {
      final station = await SaavnService.buildSmartStation(song);
      if (mounted && station.isNotEmpty) {
        setState(() {
          final existingIds = _reelSongs.map((s) => s.id).toSet();
          final newCandidates = station.where((s) => !existingIds.contains(s.id)).take(3).toList();
          if (newCandidates.isNotEmpty) {
            final insertIdx = min(_activeReelIndex + 3, _reelSongs.length);
            _reelSongs.insertAll(insertIdx, newCandidates);
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _injectWildcardExplorationTrack() async {
    try {
      final charts = await SaavnService.getCharts('trending');
      if (mounted && charts.isNotEmpty) {
        final existingIds = _reelSongs.map((s) => s.id).toSet();
        final wildcard = charts.firstWhere((w) => !existingIds.contains(w.id), orElse: () => charts.first);
        if (!existingIds.contains(wildcard.id)) {
          setState(() {
            final insertIdx = min(_activeReelIndex + 2, _reelSongs.length);
            _reelSongs.insert(insertIdx, wildcard);
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchMorePersonalizedReels() async {
    if (_reelSongs.isEmpty) return;
    final seed = _reelSongs.last;

    try {
      final more = await SaavnService.buildSmartStation(seed);
      if (mounted && more.isNotEmpty) {
        setState(() {
          final seenIds = _reelSongs.map((s) => s.id).toSet();
          for (var s in more) {
            if (!seenIds.contains(s.id)) {
              _reelSongs.add(s);
              seenIds.add(s.id);
            }
          }
        });
      }
    } catch (_) {}
  }

  // --- DYNAMIC LIKE ALGORITHM (INSTAGRAM STYLE) ---
  Future<void> _onToggleLike(Song song) async {
    final isFav = await StorageService.toggleFavorite(song);
    setState(() {}); // refresh like heart state

    if (isFav) {
      AuraToast.show(
        title: 'Added to Liked Songs',
        subtitle: 'Algorithm tuning to "${song.primaryArtist}"',
        icon: Icons.favorite_rounded,
        iconColor: const Color(0xFFF43F5E),
      );

      // Self-Learning Engine: inject 6 peer artist tracks matching this song immediately into the upcoming feed!
      try {
        final station = await SaavnService.buildSmartStation(song);
        if (mounted && station.isNotEmpty) {
          setState(() {
            final existingIds = _reelSongs.map((s) => s.id).toSet();
            final newCandidates = station.where((s) => !existingIds.contains(s.id)).take(6).toList();
            if (newCandidates.isNotEmpty) {
              final insertIndex = min(_activeReelIndex + 1, _reelSongs.length);
              _reelSongs.insertAll(insertIndex, newCandidates);
            }
          });
        }
      } catch (_) {}
    } else {
      AuraToast.show(
        title: 'Removed from Liked Songs',
        subtitle: song.title,
        icon: Icons.favorite_border_rounded,
      );
    }
  }

  void _triggerDoubleTapHeart(Offset pos, Song song) {
    HapticFeedback.mediumImpact();
    setState(() {
      _showHeartBurst = true;
      _heartBurstPos = pos;
    });

    if (!StorageService.isFavorite(song.id)) {
      _onToggleLike(song);
    }

    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _showHeartBurst = false);
    });
  }

  void _openAlgorithmSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _AlgorithmTuneSheet(
        onApplied: (newQuery) {
          setState(() {
            _isLoading = true;
            _activeReelIndex = 0;
            _reelSongs = [];
          });
          _loadInitialReelsFeed();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF070709),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFF06B6D4)),
              SizedBox(height: 16),
              Text(
                'Tuning into Aura Reels Feed...',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }

    if (_reelSongs.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF070709),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded, color: Colors.white), onPressed: widget.onBack),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.music_off_rounded, size: 48, color: Colors.white30),
              const SizedBox(height: 14),
              const Text('No songs found in Reels feed', style: TextStyle(color: Colors.white60)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadInitialReelsFeed,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF06B6D4)),
                child: const Text('Refresh', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Vertical PageView (Doom Scrolling)
          PageView.builder(
            controller: _pageController,
            physics: _showLyricsInPage ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
            scrollDirection: Axis.vertical,
            onPageChanged: _onPageChanged,
            itemCount: _reelSongs.length,
            itemBuilder: (context, index) {
              final song = _reelSongs[index];
              final isCurrent = _activeReelIndex == index;

              return _buildReelPage(song, isCurrent);
            },
          ),

          // Top Header Bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                  ),
                  onPressed: widget.onBack,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, size: 16, color: Color(0xFF06B6D4)),
                      SizedBox(width: 4),
                      Text(
                        'AURA REELS',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), shape: BoxShape.circle),
                    child: const Icon(Icons.tune_rounded, color: Color(0xFF06B6D4), size: 20),
                  ),
                  tooltip: 'Tune Algorithm',
                  onPressed: _openAlgorithmSettings,
                ),
              ],
            ),
          ),

          // Double-Tap Heart Burst Animation
          if (_showHeartBurst)
            Positioned(
              left: _heartBurstPos.dx - 48,
              top: _heartBurstPos.dy - 48,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.2, end: 1.2),
                duration: const Duration(milliseconds: 550),
                curve: Curves.elasticOut,
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: Color(0xFFF43F5E),
                      size: 96,
                      shadows: [
                        BoxShadow(color: Color(0xFFF43F5E), blurRadius: 28, spreadRadius: 4),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReelPage(Song song, bool isCurrent) {
    final isFav = StorageService.isFavorite(song.id);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AudioPlayerService.instance.togglePlayPause();
      },
      onDoubleTapDown: (details) {
        _triggerDoubleTapHeart(details.localPosition, song);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Ambient Blurred Artwork Canvas Background with Animated Deep Frosted Blur
          AuraImage(
            image: song.image,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
          AnimatedBuilder(
            animation: _lyricsAnimCtrl,
            builder: (context, _) {
              final val = _lyricsAnimCtrl.value;
              final sigma = 45.0 + (35.0 * val);
              final scrimOpacity = 0.68 + (0.16 * val);

              return BackdropFilter(
                filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: Container(
                  color: Colors.black.withOpacity(scrimOpacity),
                ),
              );
            },
          ),

          // 2. Rotating Vinyl Disc (Fades & scales down smoothly when lyrics slide up)
          Positioned(
            top: MediaQuery.of(context).padding.top + 55,
            bottom: 125,
            left: 16,
            right: 76,
            child: AnimatedBuilder(
              animation: _lyricsAnimCtrl,
              builder: (context, child) {
                final val = _lyricsAnimCtrl.value;
                if (val >= 1.0) return const SizedBox.shrink();

                return Opacity(
                  opacity: (1.0 - val).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 1.0 - (0.15 * val),
                    child: child,
                  ),
                );
              },
              child: Center(
                child: _buildRotatingVinylDisc(song, isCurrent),
              ),
            ),
          ),

          // 3. Floating Synced Lyrics (Directly over the blurred reel screen with swipe-up animation! NO BOX, NO BORDER!)
          if (_showLyricsInPage || !_lyricsAnimCtrl.isDismissed)
            Positioned(
              top: MediaQuery.of(context).padding.top + 50,
              bottom: 115,
              left: 16,
              right: 76,
              child: SlideTransition(
                position: _lyricsSlideAnim,
                child: FadeTransition(
                  opacity: _lyricsFadeAnim,
                  child: ReelsFloatingLyricsView(
                    song: song,
                    onDismiss: () => _toggleLyrics(false),
                  ),
                ),
              ),
            ),

          // 4. Right Action Rail
          Positioned(
            right: 14,
            bottom: 60,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Heart Like
                _buildActionItem(
                  icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFav ? const Color(0xFFF43F5E) : Colors.white,
                  label: isFav ? 'Liked' : 'Like',
                  onTap: () => _onToggleLike(song),
                ),
                const SizedBox(height: 14),

                // Synced Lyrics (Swipe-up / Tap toggle)
                _buildActionItem(
                  icon: _showLyricsInPage ? Icons.album_rounded : Icons.chat_bubble_outline_rounded,
                  color: _showLyricsInPage ? const Color(0xFF67E8F9) : const Color(0xFF38BDF8),
                  label: _showLyricsInPage ? 'Disc' : 'Lyrics',
                  onTap: () => _toggleLyrics(!_showLyricsInPage),
                ),
                const SizedBox(height: 14),

                // Save to Playlist (Using AppleTrackMenu playlist picker)
                _buildActionItem(
                  icon: Icons.playlist_add_rounded,
                  color: const Color(0xFFF59E0B),
                  label: 'Save',
                  onTap: () {
                    AppleTrackMenu.showPlaylistPicker(context, song);
                  },
                ),
                const SizedBox(height: 14),

                // Add to Up Next Queue
                _buildActionItem(
                  icon: Icons.queue_music_rounded,
                  color: const Color(0xFF06B6D4),
                  label: 'Queue',
                  onTap: () {
                    AudioPlayerService.instance.addToQueue(song);
                    AuraToast.show(
                      title: 'Added to Queue',
                      subtitle: song.title,
                      icon: Icons.queue_music_rounded,
                      iconColor: const Color(0xFF06B6D4),
                    );
                  },
                ),
                const SizedBox(height: 14),

                // Share
                _buildActionItem(
                  icon: Icons.share_rounded,
                  color: Colors.white,
                  label: 'Share',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: '${song.title} - ${song.artistDisplay} on AuraMusic'));
                    AuraToast.show(
                      title: 'Copied to Clipboard',
                      subtitle: song.title,
                      icon: Icons.copy_rounded,
                    );
                  },
                ),
              ],
            ),
          ),

          // 5. Bottom Metadata & Song Info Bar
          Positioned(
            left: 20,
            right: 80,
            bottom: 30,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Song Title
                Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),

                // Artists & Album
                Text(
                  song.artistDisplay,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.7), fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),

                // Live Equalizer Bar
                ListenableBuilder(
                  listenable: AudioPlayerService.instance,
                  builder: (context, _) {
                    final isPlaying = AudioPlayerService.instance.isPlaying;
                    return Row(
                      children: [
                        AuraEqualizerBars(
                          isPlaying: isPlaying,
                          size: 14,
                          color: const Color(0xFF06B6D4),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          song.durationFormatted,
                          style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 11, fontFamily: 'monospace'),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- REPAINTBOUNDARY ROTATING VINYL DISC ---
  Widget _buildRotatingVinylDisc(Song song, bool isCurrent) {
    return RepaintBoundary(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft ambient circular glow
          Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF06B6D4).withOpacity(0.28),
                  blurRadius: 40,
                  spreadRadius: 8,
                ),
              ],
            ),
          ),

          // Vinyl Outer Record Disc with Grooves
          RotationTransition(
            turns: isCurrent ? _vinylAnimCtrl : const AlwaysStoppedAnimation(0.0),
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [
                    Color(0xFF1E202B),
                    Color(0xFF0D0E15),
                    Color(0xFF181A24),
                    Color(0xFF05060A),
                  ],
                  stops: [0.35, 0.6, 0.85, 1.0],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.14), width: 2),
              ),
              child: Center(
                // Center Album Artwork Label
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.35), width: 2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AuraImage(
                        image: song.image,
                        fit: BoxFit.cover,
                        width: 96,
                        height: 96,
                      ),
                      // Center Spindle Hole
                      Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: Color(0xFF070709),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.45),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Center(
              child: Icon(icon, color: color, size: 24),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.85),
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// ALGORITHM TUNING BOTTOM SHEET
// ---------------------------------------------------------------------------
class _AlgorithmTuneSheet extends StatefulWidget {
  final ValueChanged<String> onApplied;

  const _AlgorithmTuneSheet({required this.onApplied});

  @override
  State<_AlgorithmTuneSheet> createState() => _AlgorithmTuneSheetState();
}

class _AlgorithmTuneSheetState extends State<_AlgorithmTuneSheet> {
  String _selectedLang = 'any';
  String _selectedMood = 'trending';
  String _selectedEra = '2026';

  final List<Map<String, String>> _langs = [
    {'id': 'any', 'label': 'All Languages'},
    {'id': 'hindi', 'label': 'Hindi'},
    {'id': 'bhojpuri', 'label': 'Bhojpuri'},
    {'id': 'punjabi', 'label': 'Punjabi'},
    {'id': 'english', 'label': 'International'},
  ];

  final List<Map<String, String>> _moods = [
    {'id': 'trending', 'label': '🔥 Trending Reel Audio'},
    {'id': 'party', 'label': '🎉 Party & Dance'},
    {'id': 'romantic', 'label': '❤️ Romantic Duets'},
    {'id': 'lofi', 'label': '🌙 Late Night Lo-Fi'},
    {'id': 'workout', 'label': '⚡ High Energy / Gym'},
    {'id': 'acoustic', 'label': '🎸 Indie Acoustic'},
  ];

  @override
  void initState() {
    super.initState();
    final saved = StorageService.getReelsAlgoSettings();
    if (saved.isNotEmpty) {
      _selectedLang = saved['lang'] ?? 'any';
      _selectedMood = saved['mood'] ?? 'trending';
      _selectedEra = saved['era'] ?? '2026';
    }
  }

  void _applySettings() {
    String q = '';
    if (_selectedLang != 'any') q += '$_selectedLang ';
    if (_selectedMood != 'trending') q += '$_selectedMood ';
    q += 'hits 2026';

    StorageService.saveReelsAlgoSettings({
      'lang': _selectedLang,
      'mood': _selectedMood,
      'era': _selectedEra,
      'query': q.trim(),
    });

    Navigator.pop(context);
    widget.onApplied(q.trim());

    AuraToast.show(
      title: 'Algorithm Tuned',
      subtitle: 'Feed refreshed to $_selectedLang $_selectedMood',
      icon: Icons.tune_rounded,
      iconColor: const Color(0xFF06B6D4),
    );
  }

  void _resetToAuto() {
    StorageService.saveReelsAlgoSettings({});
    Navigator.pop(context);
    widget.onApplied('trending viral reel hits 2026');

    AuraToast.show(
      title: 'Reset to Auto',
      subtitle: 'Algorithm now learns purely from your likes',
      icon: Icons.auto_awesome_rounded,
      iconColor: const Color(0xFF06B6D4),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141724),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.12))),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.tune_rounded, size: 20, color: Color(0xFF06B6D4)),
                  SizedBox(width: 8),
                  Text('Tune Reels Algorithm', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
                ],
              ),
              TextButton(
                onPressed: _resetToAuto,
                child: const Text('Reset to Auto', style: TextStyle(fontSize: 12, color: Color(0xFF06B6D4), fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Languages
          const Text('Language Priority', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFA1A1AA))),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _langs.map((l) {
              final sel = _selectedLang == l['id'];
              return ChoiceChip(
                label: Text(l['label']!),
                selected: sel,
                onSelected: (_) => setState(() => _selectedLang = l['id']!),
                selectedColor: const Color(0xFF06B6D4),
                backgroundColor: const Color(0xFF1E2235),
                labelStyle: TextStyle(color: sel ? Colors.black : Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Mood / Vibe
          const Text('Current Vibe', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFA1A1AA))),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _moods.map((m) {
              final sel = _selectedMood == m['id'];
              return ChoiceChip(
                label: Text(m['label']!),
                selected: sel,
                onSelected: (_) => setState(() => _selectedMood = m['id']!),
                selectedColor: const Color(0xFF06B6D4),
                backgroundColor: const Color(0xFF1E2235),
                labelStyle: TextStyle(color: sel ? Colors.black : Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // Apply Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _applySettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF06B6D4),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Apply & Tune Feed', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================================
// REELS FLOATING SYNCED LYRICS (NO BOX / CONTAINER - DIRECT OVERLAY ON REEL)
// =========================================================================

class ReelsFloatingLyricsView extends StatefulWidget {
  final Song song;
  final VoidCallback onDismiss;

  const ReelsFloatingLyricsView({
    super.key,
    required this.song,
    required this.onDismiss,
  });

  @override
  State<ReelsFloatingLyricsView> createState() => _ReelsFloatingLyricsViewState();
}

class _ReelsFloatingLyricsViewState extends State<ReelsFloatingLyricsView> {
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
  void didUpdateWidget(covariant ReelsFloatingLyricsView oldWidget) {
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

    try {
      final raw = await SaavnService.getLyrics(
        widget.song.id,
        title: widget.song.title,
        artist: widget.song.primaryArtist,
        album: widget.song.album,
        duration: widget.song.duration,
      );
      if (!mounted) return;

      final dur = AudioPlayerService.instance.duration;
      final lines = LyricLine.parse(
        raw,
        dur.inSeconds > 0 ? dur : Duration(seconds: widget.song.duration),
      );

      setState(() {
        _lines = lines;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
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
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
        return;
      } catch (_) {}
    }

    final estOffset = (index * 64.0).clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      estOffset,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Floating Synced Lyrics Scroll Area (Pure immersive text, zero clutter)
        Expanded(
          key: _viewportKey,
            child: _isLoading
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Color(0xFF06B6D4),
                      ),
                    ),
                  )
                : _lines.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.music_note_rounded, size: 36, color: Colors.white.withOpacity(0.35)),
                            const SizedBox(height: 10),
                            Text(
                              'Synced lyrics unavailable for this track',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.6),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListenableBuilder(
                        listenable: AudioPlayerService.instance,
                        builder: (context, _) {
                          final pos = AudioPlayerService.instance.position;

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
                                  Future.delayed(const Duration(milliseconds: 2200), () {
                                    if (mounted) {
                                      _userIsScrolling = false;
                                      _scrollToActive(_activeIndex);
                                    }
                                  });
                                }
                                return false;
                              },
                              child: ListView.builder(
                                controller: _scrollController,
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 70),
                                itemCount: _lines.length,
                                itemBuilder: (context, idx) {
                                  final line = _lines[idx];
                                  final isActive = idx == _activeIndex;
                                  final itemKey = _itemKeys.putIfAbsent(idx, () => GlobalKey());

                                  return GestureDetector(
                                    key: itemKey,
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      AudioPlayerService.instance.seek(line.timestamp);
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 250),
                                      curve: Curves.easeOutCubic,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      alignment: Alignment.centerLeft,
                                      child: AnimatedDefaultTextStyle(
                                        duration: const Duration(milliseconds: 250),
                                        style: TextStyle(
                                          fontSize: isActive ? 22 : 17,
                                          fontWeight: isActive ? FontWeight.w900 : FontWeight.w600,
                                          color: isActive ? Colors.white : Colors.white.withOpacity(0.35),
                                          letterSpacing: isActive ? -0.4 : -0.2,
                                          height: 1.35,
                                          shadows: isActive
                                              ? [
                                                  BoxShadow(
                                                    color: Colors.white.withOpacity(0.4),
                                                    blurRadius: 18,
                                                    spreadRadius: 2,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Text(line.text),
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
      );
  }
}
