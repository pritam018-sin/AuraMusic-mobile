// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Album Model

import 'song_model.dart';

class Album {
  final String id;
  final String title;
  final String subtitle;
  final String image;
  final String year;
  final String artist;
  final List<Song> songs;

  Album({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.image,
    this.year = '',
    this.artist = '',
    this.songs = const [],
  });

  factory Album.fromJson(Map<String, dynamic> json) {
    final rawTitle = json['title']?.toString() ?? '';
    final cleanTitle = rawTitle
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&#039;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .trim();

    final rawArtist = (json['music'] ?? json['artist'] ?? json['primary_artists'] ?? '')?.toString() ?? '';
    final cleanArtist = rawArtist
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&#039;', "'")
        .trim();

    var img = json['image']?.toString() ?? '';
    if (img.isNotEmpty) {
      img = img
          .replaceAll('150x150', '500x500')
          .replaceAll('50x50', '500x500')
          .replaceAll('http://', 'https://');
    } else {
      img = 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=500&auto=format&fit=crop&q=80';
    }

    return Album(
      id: json['id']?.toString() ?? '',
      title: cleanTitle.isNotEmpty ? cleanTitle : 'Unknown Album',
      subtitle: json['subtitle']?.toString() ?? json['header_desc']?.toString() ?? '',
      image: img,
      year: json['year']?.toString() ?? '',
      artist: cleanArtist,
    );
  }

  Album copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? image,
    String? year,
    String? artist,
    List<Song>? songs,
  }) {
    return Album(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      image: image ?? this.image,
      year: year ?? this.year,
      artist: artist ?? this.artist,
      songs: songs ?? this.songs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'image': image,
      'year': year,
      'artist': artist,
    };
  }
}
