import 'dart:typed_data';

enum MusicSourceType {
  online,
  device,
}

class MusicModel {
  final String id;

  final String title;
  final String artist;

  final String? album;
  final String? coverUrl;

  /// Embedded artwork extracted from audio metadata.
  final Uint8List? artworkBytes;

  /// Original source of the music.
  ///
  /// For online music this remains the remote URL even if the song
  /// has later been cached locally.
  final String source;

  final int? durationMs;

  final String? genre;

  final int? releaseYear;

  /// Songwriter / lyricist if available.
  final String? lyricist;

  /// Date this music was added to our online catalog.
  ///
  /// This is different from releaseYear.
  final DateTime? addedAt;

  /// If true, this track can be shown as the main featured track on Home.
  final bool featured;

  /// Simple playlist/category names assigned from JSON.
  ///
  /// Example:
  /// ["nowruz", "workout", "chill"]
  final List<String> playlists;

  final MusicSourceType sourceType;

  final int? localAudioId;

  const MusicModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.source,
    this.album,
    this.coverUrl,
    this.artworkBytes,
    this.durationMs,
    this.genre,
    this.releaseYear,
    this.lyricist,
    this.addedAt,
    this.featured = false,
    this.playlists = const [],
    this.sourceType = MusicSourceType.online,
    this.localAudioId,
  });

  factory MusicModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final source = _readString(
      json['audioUrl'] ??
          json['source'] ??
          json['url'],
    );

    final explicitId = _readString(
      json['id'],
    );

    final rawTitle = _readString(
      json['title'],
    );

    final rawArtist = _readString(
      json['artist'],
    );

    return MusicModel(
      id: explicitId.isNotEmpty
          ? explicitId
          : _createId(source),

      title: rawTitle.isNotEmpty
          ? rawTitle
          : _titleFromUrl(source),

      artist: rawArtist.isNotEmpty
          ? rawArtist
          : 'Unknown artist',

      album: _nullableString(
        json['album'],
      ),

      coverUrl: _nullableString(
        json['coverUrl'] ??
            json['cover'],
      ),

      source: source,

      durationMs: _readDuration(
        json,
      ),

      genre: _nullableString(
        json['genre'],
      ),

      releaseYear: _readInt(
        json['releaseYear'] ??
            json['year'],
      ),

      lyricist: _nullableString(
        json['lyricist'] ??
            json['songwriter'] ??
            json['writer'],
      ),

      addedAt: _readDate(
        json['addedAt'] ??
            json['createdAt'] ??
            json['uploadedAt'],
      ),

      featured: _readBool(
        json['featured'],
      ),

      playlists: _readStringList(
        json['playlists'] ??
            json['playlist'],
      ),

      sourceType: _readSourceType(
        json['sourceType'],
      ),

      localAudioId: _readInt(
        json['localAudioId'],
      ),
    );
  }

  MusicModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? coverUrl,
    Uint8List? artworkBytes,
    String? source,
    int? durationMs,
    String? genre,
    int? releaseYear,
    String? lyricist,
    DateTime? addedAt,
    bool? featured,
    List<String>? playlists,
    MusicSourceType? sourceType,
    int? localAudioId,

    bool clearAlbum = false,
    bool clearCoverUrl = false,
    bool clearArtwork = false,
    bool clearGenre = false,
    bool clearReleaseYear = false,
    bool clearLyricist = false,
    bool clearAddedAt = false,
    bool clearLocalAudioId = false,
  }) {
    return MusicModel(
      id: id ?? this.id,

      title: title ?? this.title,

      artist: artist ?? this.artist,

      album: clearAlbum
          ? null
          : album ?? this.album,

      coverUrl: clearCoverUrl
          ? null
          : coverUrl ?? this.coverUrl,

      artworkBytes: clearArtwork
          ? null
          : artworkBytes ?? this.artworkBytes,

      source: source ?? this.source,

      durationMs:
          durationMs ?? this.durationMs,

      genre: clearGenre
          ? null
          : genre ?? this.genre,

      releaseYear: clearReleaseYear
          ? null
          : releaseYear ?? this.releaseYear,

      lyricist: clearLyricist
          ? null
          : lyricist ?? this.lyricist,

      addedAt: clearAddedAt
          ? null
          : addedAt ?? this.addedAt,

      featured:
          featured ?? this.featured,

      playlists:
          playlists ?? this.playlists,

      sourceType:
          sourceType ?? this.sourceType,

      localAudioId: clearLocalAudioId
          ? null
          : localAudioId ?? this.localAudioId,
    );
  }

  /// Used later by Offline Gallery / cache database.
  ///
  /// Artwork bytes are intentionally not stored here because large images
  /// should not be placed inside GetStorage.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'coverUrl': coverUrl,
      'audioUrl': source,
      'durationMs': durationMs,
      'genre': genre,
      'releaseYear': releaseYear,
      'lyricist': lyricist,
      'addedAt': addedAt?.toIso8601String(),
      'featured': featured,
      'playlists': playlists,
      'sourceType': sourceType.name,
      'localAudioId': localAudioId,
    };
  }

  bool get isOnline {
    return sourceType ==
        MusicSourceType.online;
  }

  bool get isDevice {
    return sourceType ==
        MusicSourceType.device;
  }

  bool get hasArtwork {
    return (coverUrl != null &&
            coverUrl!.trim().isNotEmpty) ||
        (artworkBytes != null &&
            artworkBytes!.isNotEmpty);
  }

  bool get hasAlbum {
    return album != null &&
        album!.trim().isNotEmpty;
  }

  bool get hasGenre {
    return genre != null &&
        genre!.trim().isNotEmpty;
  }

  bool get hasLyricist {
    return lyricist != null &&
        lyricist!.trim().isNotEmpty;
  }

  bool get hasPlaylists {
    return playlists.isNotEmpty;
  }

  Duration? get duration {
    if (durationMs == null ||
        durationMs! <= 0) {
      return null;
    }

    return Duration(
      milliseconds: durationMs!,
    );
  }

  bool isInPlaylist(
    String playlist,
  ) {
    final target = playlist
        .trim()
        .toLowerCase();

    return playlists.any(
      (item) =>
          item.trim().toLowerCase() ==
          target,
    );
  }

  static int? _readDuration(
    Map<String, dynamic> json,
  ) {
    final durationMs = _readInt(
      json['durationMs'],
    );

    if (durationMs != null &&
        durationMs > 0) {
      return durationMs;
    }

    final seconds = _readInt(
      json['duration'],
    );

    if (seconds != null &&
        seconds > 0) {
      return seconds * 1000;
    }

    return null;
  }

  static String _readString(
    dynamic value,
  ) {
    if (value == null) {
      return '';
    }

    return value
        .toString()
        .trim();
  }

  static String? _nullableString(
    dynamic value,
  ) {
    final result = _readString(
      value,
    );

    if (result.isEmpty) {
      return null;
    }

    return result;
  }

  static int? _readInt(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
      value
          .toString()
          .trim(),
    );
  }

  static bool _readBool(
    dynamic value,
  ) {
    if (value is bool) {
      return value;
    }

    if (value is num) {
      return value != 0;
    }

    final text = value
        ?.toString()
        .trim()
        .toLowerCase();

    return text == 'true' ||
        text == '1' ||
        text == 'yes';
  }

  static List<String> _readStringList(
    dynamic value,
  ) {
    if (value == null) {
      return const [];
    }

    if (value is List) {
      final result = <String>[];

      for (final item in value) {
        final text = _readString(
          item,
        );

        if (text.isEmpty) {
          continue;
        }

        final exists = result.any(
          (current) =>
              current.toLowerCase() ==
              text.toLowerCase(),
        );

        if (!exists) {
          result.add(text);
        }
      }

      return result;
    }

    final text = _readString(
      value,
    );

    if (text.isEmpty) {
      return const [];
    }

    return text
        .split(',')
        .map(
          (item) => item.trim(),
        )
        .where(
          (item) => item.isNotEmpty,
        )
        .toList();
  }

  static DateTime? _readDate(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    if (value is DateTime) {
      return value;
    }

    final text = value
        .toString()
        .trim();

    if (text.isEmpty) {
      return null;
    }

    return DateTime.tryParse(
      text,
    );
  }

  static MusicSourceType _readSourceType(
    dynamic value,
  ) {
    final text = value
        ?.toString()
        .trim()
        .toLowerCase();

    if (text == 'device') {
      return MusicSourceType.device;
    }

    return MusicSourceType.online;
  }

  static String _titleFromUrl(
    String url,
  ) {
    if (url.trim().isEmpty) {
      return 'Unknown track';
    }

    try {
      final uri = Uri.parse(
        url,
      );

      if (uri.pathSegments.isEmpty) {
        return 'Unknown track';
      }

      var fileName =
          Uri.decodeComponent(
        uri.pathSegments.last,
      );

      final dot =
          fileName.lastIndexOf('.');

      if (dot > 0) {
        fileName =
            fileName.substring(
          0,
          dot,
        );
      }

      fileName = fileName
          .replaceAll('_', ' ')
          .replaceAll('-', ' ')
          .replaceAll(
            RegExp(r'\s+'),
            ' ',
          )
          .trim();

      return fileName.isEmpty
          ? 'Unknown track'
          : fileName;
    } catch (_) {
      return 'Unknown track';
    }
  }

  static String _createId(
    String input,
  ) {
    var hash = 0x811C9DC5;

    for (final byte in input.codeUnits) {
      hash ^= byte;

      hash =
          (hash * 0x01000193) &
              0xFFFFFFFF;
    }

    return 'online_${hash.toRadixString(16)}';
  }
}