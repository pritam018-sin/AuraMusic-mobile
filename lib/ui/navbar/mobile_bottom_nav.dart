// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Styled Frosted Bottom Navigation Bar for Mobile

import 'dart:ui';
import 'package:flutter/material.dart';

class MobileBottomNav extends StatelessWidget {
  final int activeTab;
  final Function(int) onTabSelected;

  const MobileBottomNav({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _NavTabItem(icon: Icons.home_rounded, label: 'Home'),
      _NavTabItem(icon: Icons.auto_awesome_rounded, label: 'Vibe'),
      _NavTabItem(icon: Icons.explore_rounded, label: 'Explore'),
      _NavTabItem(icon: Icons.search_rounded, label: 'Search'),
      _NavTabItem(icon: Icons.library_music_rounded, label: 'Library'),
    ];

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xE60D0E17),
            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.08), width: 0.8),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 56,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(tabs.length, (index) {
                  final item = tabs[index];
                  final isSelected = activeTab == index;
                  final activeColor = _getActiveColor(index);

                  return Expanded(
                    child: InkWell(
                      onTap: () => onTabSelected(index),
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.icon,
                            size: 22,
                            color: isSelected ? activeColor : Colors.white.withOpacity(0.4),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? activeColor : Colors.white.withOpacity(0.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getActiveColor(int index) {
    switch (index) {
      case 0:
        return const Color(0xFF06B6D4); // Home (Cyan)
      case 1:
        return const Color(0xFFF43F5E); // Vibe (Rose)
      case 2:
        return const Color(0xFF38BDF8); // Explore (Sky Blue)
      case 3:
        return const Color(0xFF10B981); // Search (Emerald)
      case 4:
        return const Color(0xFFA855F7); // Vault (Purple)
      default:
        return const Color(0xFF06B6D4);
    }
  }
}

class _NavTabItem {
  final IconData icon;
  final String label;

  const _NavTabItem({required this.icon, required this.label});
}
