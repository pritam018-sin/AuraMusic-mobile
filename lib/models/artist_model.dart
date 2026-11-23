// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Artist Model

class Artist {
  final String id;
  final String name;
  final String image;
  final String role;
  final int followerCount;
  final String query;

  Artist({
    required this.id,
    required this.name,
    required this.image,
    this.role = 'Artist',
    this.followerCount = 0,
    required this.query,
  });

  String get followerCountFormatted {
    if (followerCount >= 1000000) {
      return '${(followerCount / 1000000).toStringAsFixed(1)}M Fans';
    } else if (followerCount >= 1000) {
      return '${(followerCount / 1000).toStringAsFixed(0)}K Fans';
    } else if (followerCount > 0) {
      return '$followerCount Fans';
    }
    return 'Popular Artist';
  }

  factory Artist.fromJson(Map<String, dynamic> json) {
    return Artist(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Artist',
      image: json['image']?.toString() ?? 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=500&auto=format&fit=crop&q=80',
      role: json['role']?.toString() ?? 'Artist',
      followerCount: int.tryParse(json['followerCount']?.toString() ?? json['follower_count']?.toString() ?? '0') ?? 0,
      query: json['query']?.toString() ?? '${json['name'] ?? ''} hits',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'role': role,
      'followerCount': followerCount,
      'query': query,
    };
  }
}
