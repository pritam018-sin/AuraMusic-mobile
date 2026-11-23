// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Infinite Zero-DRM Audio Engine (Desktop & Mobile Apple Music UI)

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:media_kit/media_kit.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:window_manager/window_manager.dart';

import 'models/album_model.dart';
import 'models/artist_model.dart';
import 'models/song_model.dart';
import 'services/audio_player_service.dart';
import 'services/connectivity_service.dart';
import 'services/saavn_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'ui/navbar/app_navbar.dart';
import 'ui/navbar/mobile_bottom_nav.dart';
import 'ui/player/fullscreen_player.dart';
import 'ui/player/lyrics_modal.dart';
import 'ui/player/mobile_mini_player.dart';
import 'ui/player/mobile_player_sheet.dart';
import 'ui/player/player_bottom_bar.dart';
import 'ui/player/queue_drawer.dart';
import 'ui/views/album_detail_view.dart';
import 'ui/views/all_artists_view.dart';
import 'ui/views/artist_detail_view.dart';
import 'ui/views/charts_view.dart';
import 'ui/views/explore_view.dart';
import 'ui/views/favorites_view.dart';
import 'ui/views/home_view.dart';
import 'ui/views/offline_view.dart';
import 'ui/views/playlist_detail_view.dart';
import 'ui/views/search_view.dart';
import 'ui/views/vibe_view.dart';
import 'ui/widgets/aura_splash_screen.dart';
import 'ui/widgets/aura_toast.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  // Initialize Windows window manager & frameless styling
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    try {
      await windowManager.ensureInitialized();
      await Window.initialize();
      await Window.setEffect(
        effect: WindowEffect.acrylic,
        color: const Color(0xCC070709),
      );

      WindowOptions windowOptions = const WindowOptions(
        size: Size(1280, 800),
        minimumSize: Size(980, 640),
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.hidden,
        title: 'AuraMusic',
      );

      windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.show();
        await windowManager.focus();
      });
    } catch (_) {}
  }

  await StorageService.init();
  await ConnectivityService.init();

  runApp(const AuraMusicApp());
}

class AuraMusicApp extends StatelessWidget {
  const AuraMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AuraMusic',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const AuraMusicHomeShell(),
    );
  }
}

class AuraMusicHomeShell extends StatefulWidget {
  const AuraMusicHomeShell({super.key});

  @override
  State<AuraMusicHomeShell> createState() => _AuraMusicHomeShellState();
}

class _AuraMusicHomeShellState extends State<AuraMusicHomeShell> {
  int _activeTab = 0;
  int _prevTab = 0;

  bool _isQueueOpen = false;
  bool _isLyricsOpen = false;
  bool _isFullscreenOpen = false;
  bool _isMobilePlayerExpanded = false;
  bool _showSplash = true;

  String? _searchQuery;
  Artist? _selectedArtist;
  Album? _selectedAlbum;
  CuratedPlaylistInfo? _selectedPlaylistDetail;
  bool _showAllArtists = false;
  bool _isReelsModeActive = false;
  final GlobalKey<OfflineViewState> _offlineKey = GlobalKey<OfflineViewState>();

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      Permission.notification.request();
    }
  }

  void _onTabSelected(int index) {
    setState(() {
      _selectedAlbum = null;
      _selectedArtist = null;
      _selectedPlaylistDetail = null;
      _showAllArtists = false;
      _isReelsModeActive = false;
      _prevTab = _activeTab;
      _activeTab = index;
    });
  }

  void _onSearchEnter(String query) {
    setState(() {
      _searchQuery = query;
      _selectedAlbum = null;
      _selectedArtist = null;
      _selectedPlaylistDetail = null;
      _prevTab = _activeTab;
      _activeTab = 3; // Search tab in mobile (7 in desktop)
    });
  }

  void _onSelectSearchResult(Song song) {
    AudioPlayerService.instance.playSong(song);
  }

  void _openArtistPage(Artist artist) {
    StorageService.addRecentArtist(artist);
    setState(() {
      _selectedArtist = artist;
      _selectedAlbum = null;
      _selectedPlaylistDetail = null;
    });
  }

  void _openAlbumPage(Album album) {
    StorageService.addRecentAlbum(album);
    setState(() {
      _selectedAlbum = album;
      _selectedArtist = null;
      _selectedPlaylistDetail = null;
    });
  }

  Color _getTabGlowColor() {
    switch (_activeTab) {
      case 0:
        return const Color(0xFF06B6D4); // Home (cyan)
      case 1:
        return const Color(0xFFF43F5E); // Vibe (rose)
      case 2:
        return const Color(0xFF38BDF8); // Explore (sky blue)
      case 3:
        return const Color(0xFF10B981); // Search (emerald)
      case 4:
        return const Color(0xFFA855F7); // Vault (purple)
      default:
        return const Color(0xFF06B6D4);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 650 || Platform.isAndroid || Platform.isIOS;

    if (isMobile) {
      return _buildMobileShell(context);
    } else {
      return _buildDesktopShell(context);
    }
  }

  // ---------------------------------------------------------------------------
  // APPLE MUSIC MOBILE SHELL
  // ---------------------------------------------------------------------------
  Widget _buildMobileShell(BuildContext context) {
    Widget activeContent;

    if (_selectedPlaylistDetail != null) {
      activeContent = PlaylistDetailView(
        playlist: _selectedPlaylistDetail!,
        onBack: () => setState(() => _selectedPlaylistDetail = null),
      );
    } else if (_selectedAlbum != null) {
      activeContent = AlbumDetailView(
        album: _selectedAlbum!,
        onBack: () => setState(() => _selectedAlbum = null),
      );
    } else if (_selectedArtist != null) {
      activeContent = ArtistDetailView(
        artist: _selectedArtist!,
        onBack: () => setState(() => _selectedArtist = null),
      );
    } else if (_showAllArtists) {
      activeContent = AllArtistsView(
        onSelectArtist: (artist) {
          setState(() {
            _selectedArtist = artist;
            // Preserve _showAllArtists so Back button / gesture returns to All Artists list
          });
        },
        onBack: () => setState(() => _showAllArtists = false),
      );
    } else {
      switch (_activeTab) {
        case 0:
          activeContent = HomeView(
            onSearchArtist: _onSearchEnter,
            onOpenArtist: _openArtistPage,
            onOpenAlbum: _openAlbumPage,
            onOpenPlaylist: (pl) => setState(() => _selectedPlaylistDetail = pl),
            onOpenAllArtists: () => setState(() => _showAllArtists = true),
            onOpenLibrary: () => _onTabSelected(4),
          );
          break;
        case 1:
          activeContent = const VibeView();
          break;
        case 2:
          activeContent = ExploreView(
            onOpenAlbum: _openAlbumPage,
            onOpenArtist: _openArtistPage,
            onToggleReels: (active) => setState(() => _isReelsModeActive = active),
          );
          break;
        case 3:
          activeContent = SearchView(
            key: ValueKey(_searchQuery),
            initialQuery: _searchQuery,
            onOpenAlbum: _openAlbumPage,
            onOpenArtist: _openArtistPage,
          );
          break;
        case 4:
          activeContent = OfflineView(key: _offlineKey);
          break;
        default:
          activeContent = HomeView(
            onSearchArtist: _onSearchEnter,
            onOpenArtist: _openArtistPage,
            onOpenPlaylist: (pl) => setState(() => _selectedPlaylistDetail = pl),
            onOpenAllArtists: () => setState(() => _showAllArtists = true),
            onOpenLibrary: () => _onTabSelected(4),
          );
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isReelsModeActive) {
          setState(() => _isReelsModeActive = false);
        } else if (_isMobilePlayerExpanded) {
          setState(() => _isMobilePlayerExpanded = false);
        } else if (_isLyricsOpen) {
          setState(() => _isLyricsOpen = false);
        } else if (_isQueueOpen) {
          setState(() => _isQueueOpen = false);
        } else if (_selectedPlaylistDetail != null) {
          setState(() => _selectedPlaylistDetail = null);
        } else if (_selectedAlbum != null) {
          setState(() => _selectedAlbum = null);
        } else if (_selectedArtist != null) {
          setState(() => _selectedArtist = null);
        } else if (_showAllArtists) {
          setState(() => _showAllArtists = false);
        } else if (_offlineKey.currentState?.handleBack() == true) {
          return;
        } else if (_activeTab != 0) {
          setState(() => _activeTab = 0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF070709),
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            // Dynamic Ambient Glow
            Positioned(
              top: -100,
              left: -60,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 700),
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _getTabGlowColor().withOpacity(0.18),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Main Viewport
            SafeArea(
              bottom: false,
              top: !_isReelsModeActive,
              child: Column(
                children: [
                  // Minimal Header Bar
                  if (!_isReelsModeActive && _selectedAlbum == null && _selectedArtist == null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: Image.asset(
                              'assets/app_icon.png',
                              width: 32,
                              height: 32,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'AuraMusic',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // View Content
                  Expanded(child: activeContent),
                ],
              ),
            ),

            // Floating Mini-Player & Bottom Nav (Hidden in Full-Screen Reels Mode)
            if (!_isReelsModeActive)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MobileMiniPlayer(
                      onExpand: () => setState(() => _isMobilePlayerExpanded = true),
                    ),
                    MobileBottomNav(
                      activeTab: _activeTab,
                      onTabSelected: _onTabSelected,
                    ),
                  ],
                ),
              ),

            // Fullscreen Mobile Player Sheet (Expand on Tap)
            if (_isMobilePlayerExpanded)
              MobilePlayerSheet(
                onClose: () => setState(() => _isMobilePlayerExpanded = false),
              ),

            // Apple Dynamic Island Minimal Top Toast Notification Pill
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AuraToastView(),
            ),

            // Netflix / Amazon Prime Cinematic Zoom Reveal Splash Intro
            if (_showSplash)
              Positioned.fill(
                child: AuraSplashScreen(
                  onFinish: () => setState(() => _showSplash = false),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DESKTOP SHELL
  // ---------------------------------------------------------------------------
  Widget _buildDesktopShell(BuildContext context) {
    final player = AudioPlayerService.instance;
    final currentSong = player.currentSong;

    return Scaffold(
      backgroundColor: const Color(0xFF070709),
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -80,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 800),
              width: 520,
              height: 520,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _getTabGlowColor().withOpacity(0.18),
                    _getTabGlowColor().withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            right: -100,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 800),
              width: 560,
              height: 560,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    (currentSong != null ? const Color(0xFFEC4899) : const Color(0xFF6366F1)).withOpacity(0.14),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Column(
            children: [
              const SizedBox(height: 56),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: IndexedStack(
                        index: _activeTab,
                        children: [
                          HomeView(
                            onSearchArtist: _onSearchEnter,
                            onOpenArtist: _openArtistPage,
                            onOpenAlbum: _openAlbumPage,
                            onOpenPlaylist: (pl) => setState(() => _selectedPlaylistDetail = pl),
                            onOpenAllArtists: () {},
                            onOpenLibrary: () => _onTabSelected(5),
                          ),
                          const FavoritesView(),
                          const VibeView(),
                          ExploreView(
                            onOpenAlbum: _openAlbumPage,
                            onOpenArtist: _openArtistPage,
                            onToggleReels: (active) => setState(() => _isReelsModeActive = active),
                          ),
                          const ChartsView(),
                          const OfflineView(),
                          SearchView(
                            key: ValueKey(_searchQuery),
                            initialQuery: _searchQuery,
                            onOpenAlbum: _openAlbumPage,
                            onOpenArtist: _openArtistPage,
                          ),
                          AllArtistsView(
                            onSelectArtist: _openArtistPage,
                            onBack: () => setState(() => _activeTab = _prevTab),
                          ),
                          if (_selectedPlaylistDetail != null)
                            PlaylistDetailView(
                              playlist: _selectedPlaylistDetail!,
                              onBack: () => setState(() => _selectedPlaylistDetail = null),
                            )
                          else if (_selectedArtist != null)
                            ArtistDetailView(
                              artist: _selectedArtist!,
                              onBack: () => setState(() => _selectedArtist = null),
                            )
                          else if (_selectedAlbum != null)
                            AlbumDetailView(
                              album: _selectedAlbum!,
                              onBack: () => setState(() => _selectedAlbum = null),
                            )
                          else
                            const SizedBox.shrink(),
                        ],
                      ),
                    ),
                    if (_isQueueOpen)
                      QueueDrawer(
                        onClose: () => setState(() => _isQueueOpen = false),
                      ),
                  ],
                ),
              ),
              AnimatedBuilder(
                animation: AudioPlayerService.instance,
                builder: (context, _) {
                  final song = AudioPlayerService.instance.currentSong;
                  if (song == null) return const SizedBox.shrink();
                  return PlayerBottomBar(
                    onOpenLyrics: () => setState(() => _isLyricsOpen = true),
                    onOpenQueue: () => setState(() => _isQueueOpen = !_isQueueOpen),
                    onOpenFullscreen: () => setState(() => _isFullscreenOpen = true),
                  );
                },
              ),
            ],
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AppNavbar(
              activeTab: _activeTab,
              onTabSelected: _onTabSelected,
              onSearchEnter: _onSearchEnter,
              onSelectSearchResult: _onSelectSearchResult,
            ),
          ),

          AnimatedBuilder(
            animation: AudioPlayerService.instance,
            builder: (context, _) {
              final activeSong = AudioPlayerService.instance.currentSong;
              if (activeSong == null) return const SizedBox.shrink();

              return Stack(
                children: [
                  if (_isLyricsOpen)
                    LyricsModal(
                      song: activeSong,
                      onClose: () => setState(() => _isLyricsOpen = false),
                    ),
                  if (_isFullscreenOpen)
                    FullscreenPlayer(
                      onClose: () => setState(() => _isFullscreenOpen = false),
                    ),
                ],
              );
            },
          ),

          // Apple Minimal Top Toast Notification Pill
          const Positioned(
            top: 8,
            left: 0,
            right: 0,
            child: AuraToastView(),
          ),

          // Netflix / Amazon Prime Cinematic Zoom Reveal Splash Intro
          if (_showSplash)
            Positioned.fill(
              child: AuraSplashScreen(
                onFinish: () => setState(() => _showSplash = false),
              ),
            ),
        ],
      ),
    );
  }
}
