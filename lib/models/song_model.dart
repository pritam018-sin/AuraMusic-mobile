// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Zero-DRM Infinite Audio Player (Song Model)

class Song {
  final String id;
  final String title;
  final String subtitle;
  final String album;
  final int? year;
  final int duration; // in seconds
  final String image;
  final String language;
  final List<String> artists;
  final String primaryArtist;
  final String streamUrl;
  final bool hasLyrics;
  final bool isLocal;
  final String? localPath;
  final bool isLiveRadio;
  final String? playCount;
  final String? bitrate;
  final String? format;
  final String? radioCountry;
  final String? radioCodec;
  bool isFavorite;

  Song({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.album = '',
    this.year,
    required this.duration,
    required this.image,
    this.language = 'hindi',
    required this.artists,
    required this.primaryArtist,
    required this.streamUrl,
    this.hasLyrics = false,
    this.isLocal = false,
    this.localPath,
    this.isLiveRadio = false,
    this.playCount,
    this.bitrate,
    this.format,
    this.radioCountry,
    this.radioCodec,
    this.isFavorite = false,
  });

  String get durationFormatted {
    if (isLiveRadio) return 'LIVE';
    if (duration <= 0) return '--:--';
    int minutes = duration ~/ 60;
    int seconds = duration % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String get artistDisplay {
    if (artists.isNotEmpty) {
      return artists.join(', ');
    }
    return primaryArtist.isNotEmpty ? primaryArtist : subtitle;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'album': album,
      'year': year,
      'duration': duration,
      'image': image,
      'language': language,
      'artists': artists,
      'primaryArtist': primaryArtist,
      'streamUrl': streamUrl,
      'hasLyrics': hasLyrics,
      'isLocal': isLocal,
      'localPath': localPath,
      'isLiveRadio': isLiveRadio,
      'playCount': playCount,
      'bitrate': bitrate,
      'format': format,
      'radioCountry': radioCountry,
      'radioCodec': radioCodec,
      'isFavorite': isFavorite,
    };
  }

  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Unknown Title',
      subtitle: json['subtitle']?.toString() ?? '',
      album: json['album']?.toString() ?? '',
      year: json['year'] is int ? json['year'] : int.tryParse(json['year']?.toString() ?? ''),
      duration: json['duration'] is int ? json['duration'] : (int.tryParse(json['duration']?.toString() ?? '') ?? 0),
      image: json['image']?.toString() ?? 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=500&auto=format&fit=crop&q=80',
      language: json['language']?.toString() ?? 'hindi',
      artists: (json['artists'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      primaryArtist: json['primaryArtist']?.toString() ?? '',
      streamUrl: json['streamUrl']?.toString() ?? '',
      hasLyrics: json['hasLyrics'] == true,
      isLocal: json['isLocal'] == true,
      localPath: json['localPath']?.toString(),
      isLiveRadio: json['isLiveRadio'] == true,
      playCount: json['playCount']?.toString(),
      bitrate: json['bitrate']?.toString(),
      format: json['format']?.toString(),
      radioCountry: json['radioCountry']?.toString(),
      radioCodec: json['radioCodec']?.toString(),
      isFavorite: json['isFavorite'] == true,
    );
  }

  Song copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? album,
    int? year,
    int? duration,
    String? image,
    String? language,
    List<String>? artists,
    String? primaryArtist,
    String? streamUrl,
    bool? hasLyrics,
    bool? isLocal,
    String? localPath,
    bool? isLiveRadio,
    String? playCount,
    String? bitrate,
    String? format,
    String? radioCountry,
    String? radioCodec,
    bool? isFavorite,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      album: album ?? this.album,
      year: year ?? this.year,
      duration: duration ?? this.duration,
      image: image ?? this.image,
      language: language ?? this.language,
      artists: artists ?? this.artists,
      primaryArtist: primaryArtist ?? this.primaryArtist,
      streamUrl: streamUrl ?? this.streamUrl,
      hasLyrics: hasLyrics ?? this.hasLyrics,
      isLocal: isLocal ?? this.isLocal,
      localPath: localPath ?? this.localPath,
      isLiveRadio: isLiveRadio ?? this.isLiveRadio,
      playCount: playCount ?? this.playCount,
      bitrate: bitrate ?? this.bitrate,
      format: format ?? this.format,
      radioCountry: radioCountry ?? this.radioCountry,
      radioCodec: radioCodec ?? this.radioCodec,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
