// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Universal Apple Glassmorphic Artwork Image & Provider

import 'dart:io';
import 'package:flutter/material.dart';
import '../../services/connectivity_service.dart';

class AuraImage extends StatelessWidget {
  final String? image;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;

  const AuraImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;
    final raw = image?.trim() ?? '';

    if (raw.isEmpty) {
      content = _buildPlaceholder();
    } else if (raw.startsWith('http://') || raw.startsWith('https://')) {
      if (ConnectivityService.isOffline) {
        content = _buildPlaceholder();
      } else {
        content = Image.network(
          raw,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              width: width,
              height: height,
              color: const Color(0xFF161824),
              child: const Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF06B6D4)),
                ),
              ),
            );
          },
        );
      }
    } else if (raw.startsWith('assets/')) {
      content = Image.asset(
        raw,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildPlaceholder(),
      );
    } else {
      // Local storage or vault file
      final cleanPath = raw.startsWith('file://') ? raw.replaceFirst('file://', '') : raw;
      final file = File(cleanPath);
      if (file.existsSync()) {
        content = Image.file(
          file,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
        );
      } else {
        content = _buildPlaceholder();
      }
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }

  Widget _buildPlaceholder() {
    if (placeholder != null) return placeholder!;
    final iconSize = (width != null && height != null) ? (width! * 0.42).clamp(16.0, 48.0) : 22.0;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF141622),
        borderRadius: borderRadius,
      ),
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          size: iconSize,
          color: const Color(0xFF71717A),
        ),
      ),
    );
  }
}

/// Universal ImageProvider helper that handles HTTP URLs, local files, and assets seamlessly
ImageProvider auraImageProvider(String? image) {
  final raw = image?.trim() ?? '';
  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    return NetworkImage(raw);
  }
  if (raw.startsWith('assets/')) {
    return AssetImage(raw);
  }
  if (raw.isNotEmpty) {
    final cleanPath = raw.startsWith('file://') ? raw.replaceFirst('file://', '') : raw;
    final file = File(cleanPath);
    if (file.existsSync()) {
      return FileImage(file);
    }
  }
  return const AssetImage('assets/app_icon.png');
}
