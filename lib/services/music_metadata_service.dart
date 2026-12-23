import 'dart:convert';
import 'dart:typed_data';

import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;

class AudioMetadata {
  final String? title;
  final String? artist;
  final String? album;
  final String? genre;
  final int? year;
  final String? lyricist;

  final Uint8List? artworkBytes;

  const AudioMetadata({
    this.title,
    this.artist,
    this.album,
    this.genre,
    this.year,
    this.lyricist,
    this.artworkBytes,
  });

  bool get isEmpty {
    return title == null &&
        artist == null &&
        album == null &&
        genre == null &&
        year == null &&
        lyricist == null &&
        artworkBytes == null;
  }
}

class MusicMetadataService {
  final GetStorage _storage = GetStorage();

  static const int _maxReadBytes = 2 * 1024 * 1024;

  static const int _maxCachedArtworkBytes = 400 * 1024;

  Future<AudioMetadata> load(String url, {bool forceRefresh = false}) async {
    try {
      if (url.trim().isEmpty) {
        return const AudioMetadata();
      }

      if (!forceRefresh) {
        final cached = _readCache(url);

        if (cached != null) {
          return cached;
        }
      }

      final bytes = await _readBeginningOfFile(url);

      if (bytes == null || bytes.length < 10) {
        return const AudioMetadata();
      }

      final metadata = _parseId3(bytes);

      if (!metadata.isEmpty) {
        await _writeCache(url, metadata);
      }

      return metadata;
    } catch (_) {
      return const AudioMetadata();
    }
  }

  Future<Uint8List?> _readBeginningOfFile(String url) async {
    http.Client? client;

    try {
      client = http.Client();

      final request = http.Request('GET', Uri.parse(url));

      request.headers['Range'] = 'bytes=0-${_maxReadBytes - 1}';

      request.headers['Accept'] = '*/*';

      final response = await client.send(request);

      if (response.statusCode < 200 || response.statusCode >= 400) {
        return null;
      }

      final builder = BytesBuilder(copy: false);

      var received = 0;

      await for (final chunk in response.stream) {
        if (received >= _maxReadBytes) {
          break;
        }

        final remaining = _maxReadBytes - received;

        if (chunk.length <= remaining) {
          builder.add(chunk);
          received += chunk.length;
        } else {
          builder.add(chunk.sublist(0, remaining));

          received += remaining;
        }

        if (received >= _maxReadBytes) {
          break;
        }
      }

      return builder.takeBytes();
    } catch (_) {
      return null;
    } finally {
      client?.close();
    }
  }

  AudioMetadata _parseId3(Uint8List bytes) {
    try {
      if (bytes.length < 10) {
        return const AudioMetadata();
      }

      if (bytes[0] != 0x49 || bytes[1] != 0x44 || bytes[2] != 0x33) {
        return const AudioMetadata();
      }

      final version = bytes[3];

      if (version != 3 && version != 4) {
        return const AudioMetadata();
      }

      final tagSize = _synchsafeToInt(bytes, 6);

      var tagEnd = 10 + tagSize;

      if (tagEnd > bytes.length) {
        tagEnd = bytes.length;
      }

      if (tagEnd <= 10) {
        return const AudioMetadata();
      }

      var position = 10;

      final flags = bytes[5];

      final hasExtendedHeader = (flags & 0x40) != 0;

      if (hasExtendedHeader && position + 4 <= tagEnd) {
        if (version == 3) {
          final size = _int32(bytes, position);

          position += 4 + size;
        } else {
          final size = _synchsafeToInt(bytes, position);

          position += size;
        }
      }

      String? title;
      String? artist;
      String? album;
      String? genre;
      int? year;
      String? lyricist;

      Uint8List? artwork;
      Uint8List? fallbackArtwork;

      while (position + 10 <= tagEnd) {
        final frameId = ascii.decode(
          bytes.sublist(position, position + 4),
          allowInvalid: true,
        );

        if (!_validFrameId(frameId)) {
          break;
        }

        final frameSize = version == 4
            ? _synchsafeToInt(bytes, position + 4)
            : _int32(bytes, position + 4);

        if (frameSize <= 0) {
          break;
        }

        final dataStart = position + 10;
        final dataEnd = dataStart + frameSize;

        if (dataStart >= tagEnd || dataEnd > tagEnd || dataEnd > bytes.length) {
          break;
        }

        final data = Uint8List.sublistView(bytes, dataStart, dataEnd);

        switch (frameId) {
          case 'TIT2':
            title ??= _decodeTextFrame(data);
            break;
          case 'TEXT':
            lyricist ??= _decodeTextFrame(data);
            break;

          case 'TPE1':
            artist ??= _decodeTextFrame(data);
            break;

          case 'TALB':
            album ??= _decodeTextFrame(data);
            break;

          case 'TCON':
            genre ??= _decodeTextFrame(data);
            break;

          case 'TDRC':
          case 'TYER':
            final text = _decodeTextFrame(data);

            year ??= _extractYear(text);

            break;

          case 'APIC':
            final picture = _parseApic(data);

            if (picture != null) {
              if (picture.pictureType == 3) {
                artwork ??= picture.bytes;
              } else {
                fallbackArtwork ??= picture.bytes;
              }
            }

            break;
        }

        position = dataEnd;
      }

      return AudioMetadata(
        title: _clean(title),
        artist: _clean(artist),
        album: _clean(album),
        genre: _cleanGenre(genre),
        year: year,
        lyricist: _clean(lyricist),
        artworkBytes: artwork ?? fallbackArtwork,
      );
    } catch (_) {
      return const AudioMetadata();
    }
  }

  String? _decodeTextFrame(Uint8List data) {
    if (data.length < 2) {
      return null;
    }

    try {
      final encoding = data[0];

      final content = Uint8List.sublistView(data, 1);

      switch (encoding) {
        case 0:
          return latin1
              .decode(content, allowInvalid: true)
              .replaceAll('\u0000', '')
              .trim();

        case 1:
          return _decodeUtf16(content, hasBom: true);

        case 2:
          return _decodeUtf16(content, hasBom: false, bigEndian: true);

        case 3:
          return utf8
              .decode(content, allowMalformed: true)
              .replaceAll('\u0000', '')
              .trim();

        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  String _decodeUtf16(
    Uint8List bytes, {
    required bool hasBom,
    bool bigEndian = false,
  }) {
    if (bytes.length < 2) {
      return '';
    }

    var position = 0;
    var useBigEndian = bigEndian;

    if (hasBom && bytes.length >= 2) {
      if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
        useBigEndian = true;
        position = 2;
      } else if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
        useBigEndian = false;
        position = 2;
      }
    }

    final units = <int>[];

    while (position + 1 < bytes.length) {
      final value = useBigEndian
          ? (bytes[position] << 8) | bytes[position + 1]
          : bytes[position] | (bytes[position + 1] << 8);

      if (value != 0) {
        units.add(value);
      }

      position += 2;
    }

    return String.fromCharCodes(units).trim();
  }

  _PictureData? _parseApic(Uint8List data) {
    try {
      if (data.length < 5) {
        return null;
      }

      final encoding = data[0];

      var position = 1;

      final mimeEnd = _indexOfZero(data, position);

      if (mimeEnd == -1) {
        return null;
      }

      position = mimeEnd + 1;

      if (position >= data.length) {
        return null;
      }

      final pictureType = data[position];

      position++;

      if (position >= data.length) {
        return null;
      }

      if (encoding == 1 || encoding == 2) {
        final descriptionEnd = _indexOfDoubleZero(data, position);

        if (descriptionEnd == -1) {
          return null;
        }

        position = descriptionEnd + 2;
      } else {
        final descriptionEnd = _indexOfZero(data, position);

        if (descriptionEnd == -1) {
          return null;
        }

        position = descriptionEnd + 1;
      }

      if (position >= data.length) {
        return null;
      }

      final imageBytes = Uint8List.fromList(data.sublist(position));

      if (imageBytes.length < 32) {
        return null;
      }

      return _PictureData(pictureType: pictureType, bytes: imageBytes);
    } catch (_) {
      return null;
    }
  }

  int _indexOfZero(Uint8List data, int start) {
    for (var i = start; i < data.length; i++) {
      if (data[i] == 0) {
        return i;
      }
    }

    return -1;
  }

  int _indexOfDoubleZero(Uint8List data, int start) {
    var i = start;

    while (i + 1 < data.length) {
      if (data[i] == 0 && data[i + 1] == 0) {
        return i;
      }

      i += 2;
    }

    return -1;
  }

  int _synchsafeToInt(Uint8List data, int offset) {
    return ((data[offset] & 0x7F) << 21) |
        ((data[offset + 1] & 0x7F) << 14) |
        ((data[offset + 2] & 0x7F) << 7) |
        (data[offset + 3] & 0x7F);
  }

  int _int32(Uint8List data, int offset) {
    return (data[offset] << 24) |
        (data[offset + 1] << 16) |
        (data[offset + 2] << 8) |
        data[offset + 3];
  }

  bool _validFrameId(String value) {
    if (value.length != 4) {
      return false;
    }

    for (final code in value.codeUnits) {
      final isNumber = code >= 48 && code <= 57;

      final isLetter = code >= 65 && code <= 90;

      if (!isNumber && !isLetter) {
        return false;
      }
    }

    return true;
  }

  int? _extractYear(String? value) {
    if (value == null) {
      return null;
    }

    final match = RegExp(r'(19|20)\d{2}').firstMatch(value);

    if (match == null) {
      return null;
    }

    return int.tryParse(match.group(0)!);
  }

  String? _clean(String? value) {
    final result = value?.trim() ?? '';

    if (result.isEmpty) {
      return null;
    }

    return result;
  }

  String? _cleanGenre(String? value) {
    var result = value?.trim() ?? '';

    if (result.isEmpty) {
      return null;
    }

    result = result.replaceFirst(RegExp(r'^\(\d+\)'), '');

    result = result.trim();

    return result.isEmpty ? null : result;
  }

  AudioMetadata? _readCache(String url) {
    try {
      final value = _storage.read(_cacheKey(url));

      if (value is! Map) {
        return null;
      }

      final map = Map<String, dynamic>.from(value);

      Uint8List? artwork;

      final artworkBase64 = map['artwork'];

      if (artworkBase64 is String && artworkBase64.isNotEmpty) {
        try {
          artwork = base64Decode(artworkBase64);
        } catch (_) {
          artwork = null;
        }
      }

     return AudioMetadata(
  title: map['title']?.toString(),
  artist: map['artist']?.toString(),
  album: map['album']?.toString(),
  genre: map['genre']?.toString(),
  year: map['year'] is int
      ? map['year'] as int
      : int.tryParse(
          '${map['year'] ?? ''}',
        ),
  lyricist: map['lyricist']?.toString(),
  artworkBytes: artwork,
);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(String url, AudioMetadata metadata) async {
    try {
      String? artwork;

      final bytes = metadata.artworkBytes;

      if (bytes != null &&
          bytes.isNotEmpty &&
          bytes.length <= _maxCachedArtworkBytes) {
        artwork = base64Encode(bytes);
      }

      await _storage.write(_cacheKey(url), {
        'title': metadata.title,
        'artist': metadata.artist,
        'album': metadata.album,
        'genre': metadata.genre,
        'year': metadata.year,
        'artwork': artwork,
      });
    } catch (_) {}
  }

  String _cacheKey(String url) {
    var hash = 0x811C9DC5;

    for (final code in url.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }

    return 'music_metadata_${hash.toRadixString(16)}';
  }
}

class _PictureData {
  final int pictureType;
  final Uint8List bytes;

  const _PictureData({required this.pictureType, required this.bytes});
}
