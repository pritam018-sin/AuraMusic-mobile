// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - FunZone & Vibe Station Models

import 'package:flutter/material.dart';

class FunStation {
  final String id;
  final String title;
  final String subtitle;
  final String tagline;
  final Color accentColor;
  final IconData icon;
  final String coverImage;
  final List<String> queries;
  final List<Color> gradient;
  final String emoji;

  const FunStation({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.tagline,
    required this.accentColor,
    required this.icon,
    required this.coverImage,
    required this.queries,
    required this.gradient,
    required this.emoji,
  });

  String get query => queries.isNotEmpty ? queries.first : title;
}

class StationCatalog {
  static const List<FunStation> stations = [
    FunStation(
      id: 'nai-ki-dukan',
      title: 'Nai Ki Dukan',
      subtitle: 'Kumar Sanu, Udit Narayan, Alka Yagnik, Altaf Raja 90s Saloon Hits',
      tagline: 'Sheesha, scissors ki krr-krr aur cassette recorder ka jaadu ✂️📻',
      accentColor: Color(0xFFF59E0B),
      icon: Icons.content_cut_rounded,
      coverImage: 'https://images.unsplash.com/photo-1503951914875-452162b0f3f1?w=800&auto=format&fit=crop&q=80',
      queries: [
        'Kumar Sanu hits',
        'Udit Narayan 90s',
        'Altaf Raja',
        'Alka Yagnik 90s hits',
        '90s bollywood classic hits'
      ],
      gradient: [Color(0x33F59E0B), Color(0x33EA580C), Color(0x33DC2626)],
      emoji: '✂️',
    ),
    FunStation(
      id: 'late-night-coding',
      title: 'Late Night Coding',
      subtitle: 'Deep focus Hindi instrumental Lo-Fi, chill beats, peaceful flow',
      tagline: 'Dark mode, glowing terminal aur distraction-free flow state 💻✨',
      accentColor: Color(0xFF6366F1),
      icon: Icons.code_rounded,
      coverImage: 'https://images.unsplash.com/photo-1555066931-4365d14bab8c?w=800&auto=format&fit=crop&q=80',
      queries: [
        'Hindi lofi',
        'Bollywood lofi',
        'Arijit Singh lofi',
        'Midnight lofi study',
        'Chill lofi beats'
      ],
      gradient: [Color(0x336366F1), Color(0x339333EA), Color(0x3306B6D4)],
      emoji: '💻',
    ),
    FunStation(
      id: 'chai-ki-tapri',
      title: 'Chai Ki Tapri / Chatpate',
      subtitle: 'Fast-tempo Mumbai street beats, quirky Bollywood pop, desi dance',
      tagline: 'Kadak adrak wali chai, cutting glass aur desi tapori energy ☕⚡',
      accentColor: Color(0xFFF43F5E),
      icon: Icons.coffee_rounded,
      coverImage: 'https://images.unsplash.com/photo-1544787219-7f47ccb76574?w=800&auto=format&fit=crop&q=80',
      queries: [
        'Mumbai tapori dance',
        'Govinda hits',
        'Bollywood dance party',
        'Dhinchak desi dance',
        'Honey Singh party hits'
      ],
      gradient: [Color(0x33F43F5E), Color(0x33DB2777), Color(0x33EAB308)],
      emoji: '☕',
    ),
    FunStation(
      id: 'window-seat',
      title: 'Bus / Train Window Seat',
      subtitle: 'Indie acoustic, melancholic travel melodies (Mohit, Prateek, Anuv style)',
      tagline: 'Thandi hawa, kaan me earphones aur khoyi hui yaadein 🪟🚆',
      accentColor: Color(0xFF14B8A6),
      icon: Icons.explore_rounded,
      coverImage: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=800&auto=format&fit=crop&q=80',
      queries: [
        'Mohit Chauhan hits',
        'Prateek Kuhad',
        'Anuv Jain',
        'Bollywood indie acoustic',
        'KK evergreen'
      ],
      gradient: [Color(0x3310B981), Color(0x330D9488), Color(0x330284C7)],
      emoji: '🪟',
    ),
  ];
}
