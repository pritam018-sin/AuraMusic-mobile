// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Top Capsule Navbar matching AuraMusic Navbar.jsx

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../../models/song_model.dart';
import '../../services/audio_player_service.dart';
import '../../services/saavn_service.dart';
import '../../services/storage_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/aura_image.dart';

class AppNavbar extends StatefulWidget {
  final int activeTab;
  final ValueChanged<int> onTabSelected;
  final ValueChanged<String>? onSearchEnter;
  final ValueChanged<Song>? onSelectSearchResult;

  const AppNavbar({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
    this.onSearchEnter,
    this.onSelectSearchResult,
  });

  @override
  State<AppNavbar> createState() => _AppNavbarState();
}

class _AppNavbarState extends State<AppNavbar> with WindowListener, SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<Song> _liveResults = [];
  bool _isSearching = false;
  bool _showDropdown = false;
  Timer? _debounceTimer;
  bool _isMaximized = false;
  late AnimationController _discRotator;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _checkMaximized();

    _discRotator = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _searchFocusNode.addListener(() {
      if (_searchFocusNode.hasFocus && _searchController.text.trim().isNotEmpty) {
        setState(() => _showDropdown = true);
      }
    });
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _discRotator.dispose();
    super.dispose();
  }

  Future<void> _checkMaximized() async {
    final max = await windowManager.isMaximized();
    if (mounted) setState(() => _isMaximized = max);
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _isMaximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _isMaximized = false);
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _liveResults = [];
        _isSearching = false;
        _showDropdown = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      final results = await SaavnService.search(query.trim(), limit: 6);
      if (mounted) {
        setState(() {
          _liveResults = results;
          _isSearching = false;
          _showDropdown = results.isNotEmpty;
        });
      }
    });
  }

  void _submitSearch(String query) {
    if (query.trim().isNotEmpty) {
      setState(() => _showDropdown = false);
      _searchFocusNode.unfocus();
      widget.onSearchEnter?.call(query.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = AudioPlayerService.instance;
    final offlineCount = StorageService.getOfflineSongs().length;

    // Tabs matching Navbar.jsx
    final navItems = [
      {'id': 0, 'label': 'Home', 'icon': Icons.home_rounded},
      {'id': 1, 'label': 'Library', 'icon': Icons.favorite_rounded},
      {'id': 2, 'label': 'Radio', 'icon': Icons.radio_rounded, 'badge': 'LIVE'},
      {'id': 3, 'label': 'Vibe', 'icon': Icons.auto_awesome_rounded},
      {'id': 4, 'label': 'Moods', 'icon': Icons.headphones_rounded},
      {'id': 5, 'label': 'Charts', 'icon': Icons.local_fire_department_rounded, 'badge': 'Top 50'},
      {'id': 6, 'label': 'Vault', 'icon': Icons.folder_special_rounded, 'badge': offlineCount > 0 ? '$offlineCount' : null},
    ];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Main Fixed Navbar Header
        Container(
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFF070709).withOpacity(0.88),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withOpacity(0.06),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              // ---------------------------------------------------------- //
              // 1. LEFT CORNER: BRAND LOGO & ZERO-DRM BADGE
              // ---------------------------------------------------------- //
              Padding(
                padding: const EdgeInsets.only(left: 18, right: 12),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => widget.onTabSelected(0), // Go Home
                    child: Row(
                      children: [
                        // Squircle Brand Gradient Box with Disc3
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFF43F5E), Color(0xFFEC4899), Color(0xFF4F46E5)],
                              begin: Alignment.bottomLeft,
                              end: Alignment.topRight,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF43F5E).withOpacity(0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              )
                            ],
                          ),
                          child: AnimatedBuilder(
                            animation: _discRotator,
                            builder: (context, child) {
                              return Transform.rotate(
                                angle: player.isPlaying ? _discRotator.value * 2 * 3.14159265 : 0,
                                child: child,
                              );
                            },
                            child: Center(
                              child: Image.asset(
                                'assets/app_icon.png',
                                width: 20,
                                height: 20,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.album_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Title + PRO + Subtitle
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'AuraMusic',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: const Color(0x3322D3EE),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: const Color(0x6622D3EE), width: 0.8),
                                  ),
                                  child: const Text(
                                    'PRO',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF22D3EE),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),
                            Row(
                              children: [
                                const Icon(Icons.verified_user_rounded, color: Color(0xFF10B981), size: 10),
                                const SizedBox(width: 3),
                                Text(
                                  'Zero-DRM 320k',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontFamily: 'monospace',
                                    color: Colors.white.withOpacity(0.45),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Window Drag region on left spacer
              const Expanded(
                flex: 1,
                child: DragToMoveArea(child: SizedBox(height: 56)),
              ),

              // ---------------------------------------------------------- //
              // 2. MIDDLE CENTER: DESKTOP CAPSULE NAVBAR PILLS
              // ---------------------------------------------------------- //
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFF121218).withOpacity(0.92),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withOpacity(0.10), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: navItems.map((item) {
                    final tabId = item['id'] as int;
                    final isCurrent = widget.activeTab == tabId;
                    final icon = item['icon'] as IconData;
                    final label = item['label'] as String;
                    final badge = item['badge'] as String?;

                    return _NavPill(
                      label: label,
                      icon: icon,
                      badge: badge,
                      isActive: isCurrent,
                      onTap: () {
                        setState(() => _showDropdown = false);
                        widget.onTabSelected(tabId);
                      },
                    );
                  }).toList(),
                ),
              ),

              // Window Drag region on right spacer
              const Expanded(
                flex: 1,
                child: DragToMoveArea(child: SizedBox(height: 56)),
              ),

              // ---------------------------------------------------------- //
              // 3. RIGHT CORNER: SEARCH BAR + WINDOW CONTROLS
              // ---------------------------------------------------------- //
              Row(
                children: [
                  // Desktop Search Bar
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: _searchFocusNode.hasFocus ? 240 : 200,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF181822).withOpacity(0.92),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _searchFocusNode.hasFocus
                            ? const Color(0xFF22D3EE)
                            : Colors.white.withOpacity(0.12),
                        width: 1,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, size: 16, color: Color(0xFFA1A1AA)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            onChanged: _onSearchChanged,
                            onSubmitted: _submitSearch,
                            style: const TextStyle(fontSize: 12, color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'Search songs, artists...',
                              hintStyle: TextStyle(fontSize: 11.5, color: Color(0xFF71717A)),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_isSearching)
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF22D3EE)),
                          )
                        else if (_searchController.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                            child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFFA1A1AA)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Window Control Buttons (Minimize, Maximize, Close)
                  Row(
                    children: [
                      _TitlebarButton(
                        icon: Icons.remove_rounded,
                        onPressed: () => windowManager.minimize(),
                        hoverColor: Colors.white.withOpacity(0.1),
                        iconColor: Colors.white70,
                      ),
                      _TitlebarButton(
                        icon: _isMaximized ? Icons.crop_square_rounded : Icons.crop_square_sharp,
                        onPressed: () async {
                          if (await windowManager.isMaximized()) {
                            windowManager.unmaximize();
                          } else {
                            windowManager.maximize();
                          }
                        },
                        hoverColor: Colors.white.withOpacity(0.1),
                        iconColor: Colors.white70,
                      ),
                      _TitlebarButton(
                        icon: Icons.close_rounded,
                        onPressed: () => windowManager.close(),
                        hoverColor: const Color(0xFFE11D48),
                        iconColor: Colors.white70,
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ],
          ),
        ),

        // Live Search Results Dropdown Overlay
        if (_showDropdown && _liveResults.isNotEmpty)
          Positioned(
            top: 52,
            right: 120,
            width: 320,
            child: Material(
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF101018).withOpacity(0.96),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.15)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.65),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'TOP RESULTS',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF71717A), letterSpacing: 0.5),
                          ),
                          Text(
                            'Press Enter for full tab',
                            style: TextStyle(fontSize: 10, fontFamily: 'monospace', color: AppTheme.cyanAccent.withOpacity(0.9)),
                          ),
                        ],
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 8),
                    ...List.generate(_liveResults.length, (idx) {
                      final song = _liveResults[idx];
                      return _SearchResultRow(
                        song: song,
                        onTap: () {
                          setState(() => _showDropdown = false);
                          _searchFocusNode.unfocus();
                          widget.onSelectSearchResult?.call(song);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NavPill extends StatefulWidget {
  final String label;
  final IconData icon;
  final String? badge;
  final bool isActive;
  final VoidCallback onTap;

  const _NavPill({
    required this.label,
    required this.icon,
    this.badge,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_NavPill> createState() => _NavPillState();
}

class _NavPillState extends State<_NavPill> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color textColor = const Color(0xFFA1A1AA);
    Color iconColor = const Color(0xFFA1A1AA);
    BoxDecoration decoration = const BoxDecoration(color: Colors.transparent);

    if (widget.isActive) {
      textColor = Colors.white;
      iconColor = const Color(0xFF22D3EE);
      decoration = BoxDecoration(
        color: const Color(0x2B06B6D4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xB322D3EE), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF06B6D4).withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      );
    } else if (_isHovered) {
      textColor = Colors.white;
      iconColor = Colors.white;
      decoration = BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
      );
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: decoration,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 14, color: iconColor),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: widget.isActive ? FontWeight.w700 : FontWeight.w500,
                  color: textColor,
                ),
              ),
              if (widget.badge != null) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: widget.badge == 'LIVE'
                        ? const Color(0xFFEF4444)
                        : (widget.isActive ? const Color(0xFF22D3EE) : Colors.white.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.badge!,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      color: (widget.badge != 'LIVE' && widget.isActive) ? Colors.black : Colors.white,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchResultRow extends StatefulWidget {
  final Song song;
  final VoidCallback onTap;

  const _SearchResultRow({required this.song, required this.onTap});

  @override
  State<_SearchResultRow> createState() => _SearchResultRowState();
}

class _SearchResultRowState extends State<_SearchResultRow> {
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          margin: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: _isHovered ? Colors.white.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              AuraImage(
                image: widget.song.image,
                width: 34,
                height: 34,
                borderRadius: BorderRadius.circular(6),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isHovered ? const Color(0xFF67E8F9) : Colors.white,
                      ),
                    ),
                    Text(
                      widget.song.artistDisplay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: Color(0xFFA1A1AA)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.song.durationFormatted,
                style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: Color(0xFF71717A)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitlebarButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color hoverColor;
  final Color iconColor;

  const _TitlebarButton({
    required this.icon,
    required this.onPressed,
    required this.hoverColor,
    required this.iconColor,
  });

  @override
  State<_TitlebarButton> createState() => _TitlebarButtonState();
}

class _TitlebarButtonState extends State<_TitlebarButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: Container(
          width: 32,
          height: 28,
          decoration: BoxDecoration(
            color: _isHovered ? widget.hoverColor : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(widget.icon, size: 14, color: _isHovered ? Colors.white : widget.iconColor),
        ),
      ),
    );
  }
}
