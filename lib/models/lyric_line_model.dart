// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Synced Lyric Engine Model

class LyricLine {
  final Duration timestamp;
  final String text;

  LyricLine({
    required this.timestamp,
    required this.text,
  });

  /// Robust parser for LRC format and plain lyrics
  static List<LyricLine> parse(String? raw, Duration songDuration) {
    if (raw == null || raw.trim().isEmpty) return [];

    final lines = raw.split('\n');
    final List<LyricLine> timedLines = [];
    final List<String> plainLines = [];

    final lrcRegex = RegExp(r'^\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\](.*)$');

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final match = lrcRegex.firstMatch(trimmed);
      if (match != null) {
        final minutes = int.tryParse(match.group(1) ?? '0') ?? 0;
        final seconds = int.tryParse(match.group(2) ?? '0') ?? 0;
        final rawMillis = match.group(3) ?? '0';
        int millis = int.tryParse(rawMillis) ?? 0;
        if (rawMillis.length == 2) millis *= 10;

        final text = (match.group(4) ?? '').trim();
        if (text.isNotEmpty) {
          timedLines.add(
            LyricLine(
              timestamp: Duration(minutes: minutes, seconds: seconds, milliseconds: millis),
              text: text,
            ),
          );
        }
      } else {
        plainLines.add(trimmed);
      }
    }

    if (timedLines.isNotEmpty) {
      timedLines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return timedLines;
    }

    // If lyrics are plain text without timestamps, distribute them evenly across the song
    if (plainLines.isNotEmpty) {
      final totalSeconds = songDuration.inSeconds > 10 ? songDuration.inSeconds : 180;
      final introDelay = 12; // average intro time
      final availableSeconds = (totalSeconds - introDelay).clamp(10, totalSeconds);
      final step = availableSeconds / plainLines.length;

      for (int i = 0; i < plainLines.length; i++) {
        final sec = introDelay + (i * step);
        timedLines.add(
          LyricLine(
            timestamp: Duration(milliseconds: (sec * 1000).toInt()),
            text: plainLines[i],
          ),
        );
      }
    }

    return timedLines;
  }
}
