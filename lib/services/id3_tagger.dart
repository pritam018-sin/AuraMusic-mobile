// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Pure Dart Zero-Dependency ID3v2.3 Tagger with APIC Artwork

import 'dart:convert';
import 'dart:typed_data';

class Id3Tagger {
  /// Encodes text as UTF-16LE with Byte Order Mark (0xFF, 0xFE)
  static Uint8List _encodeUtf16Le(String text) {
    final builder = BytesBuilder();
    builder.add([0x01]); // 0x01 = UTF-16 with BOM
    builder.add([0xFF, 0xFE]); // BOM
    for (int codeUnit in text.codeUnits) {
      builder.add([codeUnit & 0xFF, (codeUnit >> 8) & 0xFF]);
    }
    return builder.toBytes();
  }

  /// Creates a standard ID3v2.3 frame: 4-byte ID + 4-byte size + 2-byte flags + data
  static Uint8List _createFrame(String frameId, Uint8List data) {
    final builder = BytesBuilder();
    builder.add(ascii.encode(frameId));
    final size = data.length;
    builder.add([
      (size >> 24) & 0xFF,
      (size >> 16) & 0xFF,
      (size >> 8) & 0xFF,
      size & 0xFF,
    ]);
    builder.add([0x00, 0x00]); // Flags
    builder.add(data);
    return builder.toBytes();
  }

  /// Creates APIC (Attached Picture / Cover Art) frame
  static Uint8List _createApicFrame(Uint8List imageBytes, {String mimeType = 'image/jpeg'}) {
    final builder = BytesBuilder();
    builder.add([0x00]); // 0x00 = ISO-8859-1 encoding for MIME and description
    builder.add(ascii.encode(mimeType));
    builder.add([0x00]); // Null terminator for MIME
    builder.add([0x03]); // Picture type: 0x03 = Cover (front)
    builder.add([0x00]); // Empty description null terminator
    builder.add(imageBytes);
    return _createFrame('APIC', builder.toBytes());
  }

  /// Embeds ID3v2.3 metadata (Title, Artist, Album, Year, APIC Poster) into MP3 bytes
  static Uint8List embedMetadata({
    required Uint8List mp3Bytes,
    required String title,
    required String artist,
    required String album,
    int? year,
    Uint8List? artworkBytes,
    String mimeType = 'image/jpeg',
  }) {
    // 1. Strip existing ID3v2 tag if present at start of audio
    int audioStartIndex = 0;
    if (mp3Bytes.length >= 10 &&
        mp3Bytes[0] == 0x49 && // 'I'
        mp3Bytes[1] == 0x44 && // 'D'
        mp3Bytes[2] == 0x33) {  // '3'
      final b6 = mp3Bytes[6] & 0x7F;
      final b7 = mp3Bytes[7] & 0x7F;
      final b8 = mp3Bytes[8] & 0x7F;
      final b9 = mp3Bytes[9] & 0x7F;
      final existingTagSize = (b6 << 21) | (b7 << 14) | (b8 << 7) | b9;
      audioStartIndex = 10 + existingTagSize;
      if (audioStartIndex > mp3Bytes.length) {
        audioStartIndex = 0;
      }
    }

    final audioBytes = audioStartIndex > 0 ? mp3Bytes.sublist(audioStartIndex) : mp3Bytes;

    // 2. Build ID3v2 frames
    final framesBuilder = BytesBuilder();

    if (title.trim().isNotEmpty) {
      framesBuilder.add(_createFrame('TIT2', _encodeUtf16Le(title.trim())));
    }
    if (artist.trim().isNotEmpty) {
      framesBuilder.add(_createFrame('TPE1', _encodeUtf16Le(artist.trim())));
    }
    if (album.trim().isNotEmpty) {
      framesBuilder.add(_createFrame('TALB', _encodeUtf16Le(album.trim())));
    }
    if (year != null && year > 0) {
      framesBuilder.add(_createFrame('TYER', ascii.encode('$year')));
    }
    if (artworkBytes != null && artworkBytes.isNotEmpty) {
      framesBuilder.add(_createApicFrame(artworkBytes, mimeType: mimeType));
    }

    final framesData = framesBuilder.toBytes();
    final framesSize = framesData.length;

    // 3. Build 10-byte ID3v2.3 Header with syncsafe integer size
    final headerBuilder = BytesBuilder();
    headerBuilder.add([0x49, 0x44, 0x33]); // "ID3"
    headerBuilder.add([0x03, 0x00]); // Version 2.3
    headerBuilder.add([0x00]); // Flags
    headerBuilder.add([
      (framesSize >> 21) & 0x7F,
      (framesSize >> 14) & 0x7F,
      (framesSize >> 7) & 0x7F,
      framesSize & 0x7F,
    ]);

    // 4. Combine Header + Frames + Audio
    final finalResult = BytesBuilder();
    finalResult.add(headerBuilder.toBytes());
    finalResult.add(framesData);
    finalResult.add(audioBytes);

    return finalResult.toBytes();
  }
}
