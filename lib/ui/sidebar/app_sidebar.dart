// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Navigation Sidebar

import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class AppSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const AppSidebar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: const Color(0xFF0C0E14).withOpacity(0.95),
        border: Border(
          right: BorderSide(
            color: Colors.white.withOpacity(0.06),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: AppTheme.auraGradient,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.cyanAccent.withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      )
                    ],
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: Colors.black,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AuraMusic',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      'Infinite Stream',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Menu items
          _NavSectionTitle(title: 'DISCOVER'),
          _NavItem(
            icon: Icons.auto_awesome_rounded,
            title: 'Vibe & Home',
            badge: 'LIVE',
            isSelected: selectedIndex == 0,
            onTap: () => onTabSelected(0),
          ),
          _NavItem(
            icon: Icons.local_fire_department_rounded,
            title: 'The Fun Zone',
            badge: 'HOT',
            badgeColor: AppTheme.pinkAccent,
            isSelected: selectedIndex == 1,
            onTap: () => onTabSelected(1),
          ),
          _NavItem(
            icon: Icons.search_rounded,
            title: 'Search & Explore',
            isSelected: selectedIndex == 2,
            onTap: () => onTabSelected(2),
          ),
          _NavItem(
            icon: Icons.trending_up_rounded,
            title: 'Top Charts',
            isSelected: selectedIndex == 3,
            onTap: () => onTabSelected(3),
          ),

          const SizedBox(height: 16),
          _NavSectionTitle(title: 'MY LIBRARY'),
          _NavItem(
            icon: Icons.folder_special_rounded,
            title: 'Offline Files',
            isSelected: selectedIndex == 4,
            onTap: () => onTabSelected(4),
          ),
          _NavItem(
            icon: Icons.favorite_rounded,
            title: 'Favorites',
            isSelected: selectedIndex == 5,
            onTap: () => onTabSelected(5),
          ),

          const Spacer(),

          // Bottom Engine Pill
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF141724),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.06),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.headphones_rounded,
                    color: AppTheme.cyanAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Native Engine',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Zero-DRM 320kbps',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: AppTheme.cyanAccent.withOpacity(0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavSectionTitle extends StatelessWidget {
  final String title;
  const _NavSectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, bottom: 8, top: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Color(0xFF555E70),
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final IconData icon;
  final String title;
  final String? badge;
  final Color? badgeColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.title,
    this.badge,
    this.badgeColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected;
    final color = active ? AppTheme.cyanAccent : (_isHovered ? Colors.white : AppTheme.textSecondary);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: active
                ? AppTheme.cyanAccent.withOpacity(0.12)
                : (_isHovered ? Colors.white.withOpacity(0.04) : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
            border: active
                ? Border.all(
                    color: AppTheme.cyanAccent.withOpacity(0.28),
                    width: 0.8,
                  )
                : null,
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 18, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
              if (widget.badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: (widget.badgeColor ?? AppTheme.cyanAccent).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    widget.badge!,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: widget.badgeColor ?? AppTheme.cyanAccent,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
