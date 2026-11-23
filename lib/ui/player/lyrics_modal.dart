// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Synced Apple Lyrics Modal

import 'package:flutter/material.dart';
import '../../models/song_model.dart';
import 'apple_lyrics_view.dart';

class LyricsModal extends StatelessWidget {
  final Song song;
  final VoidCallback onClose;

  const LyricsModal({
    super.key,
    required this.song,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.82),
      child: Center(
        child: Container(
          width: 620,
          height: 680,
          margin: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.6),
                blurRadius: 40,
                offset: const Offset(0, 14),
              )
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: AppleLyricsView(
            song: song,
            onClose: onClose,
          ),
        ),
      ),
    );
  }
}
