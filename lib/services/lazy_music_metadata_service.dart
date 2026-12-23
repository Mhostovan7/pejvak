import 'dart:async';

import '../models/music_model.dart';
import 'music_metadata_service.dart';

class LazyMusicMetadataService {
  LazyMusicMetadataService._();

  static final LazyMusicMetadataService instance =
      LazyMusicMetadataService._();

  static const int maxConcurrentLoads = 10;

  final MusicMetadataService _metadataService =
      MusicMetadataService();

  final Map<String, MusicModel> _memoryCache = {};

  final Map<String, Future<MusicModel>> _activeFutures = {};

  final Map<String, _MetadataJob> _waitingJobs = {};

  final Set<String> _visibleSources = {};

  int _activeLoads = 0;

  void markVisible(
    MusicModel music,
  ) {
    final source = music.source.trim();

    if (source.isEmpty) {
      return;
    }

    _visibleSources.add(source);
  }

  void markInvisible(
    MusicModel music,
  ) {
    final source = music.source.trim();

    if (source.isEmpty) {
      return;
    }

    _visibleSources.remove(source);

    final job =
        _waitingJobs.remove(source);

    if (job != null &&
        !job.completer.isCompleted) {
      job.completer.complete(
        music,
      );
    }
  }

  Future<MusicModel> load(
    MusicModel music,
  ) {
    final source = music.source.trim();

    if (source.isEmpty ||
        !music.isOnline) {
      return Future.value(music);
    }

    final cached =
        _memoryCache[source];

    if (cached != null) {
      return Future.value(
        _mergeWithLatest(
          music,
          cached,
        ),
      );
    }

    final active =
        _activeFutures[source];

    if (active != null) {
      return active;
    }

    final waiting =
        _waitingJobs[source];

    if (waiting != null) {
      return waiting.completer.future;
    }

    final completer =
        Completer<MusicModel>();

    _waitingJobs[source] =
        _MetadataJob(
      music: music,
      completer: completer,
    );

    _processQueue();

    return completer.future;
  }

  void _processQueue() {
    while (_activeLoads <
        maxConcurrentLoads) {
      final nextJob =
          _takeNextVisibleJob();

      if (nextJob == null) {
        return;
      }

      final source =
          nextJob.music.source.trim();

      _waitingJobs.remove(source);

      _activeLoads++;

      final future =
          _runJob(nextJob);

      _activeFutures[source] =
          nextJob.completer.future;

      future.whenComplete(() {
        _activeFutures.remove(source);

        if (_activeLoads > 0) {
          _activeLoads--;
        }

        _processQueue();
      });
    }
  }

  _MetadataJob? _takeNextVisibleJob() {
    for (final entry
        in _waitingJobs.entries) {
      final source = entry.key;

      if (!_visibleSources.contains(
        source,
      )) {
        continue;
      }

      return entry.value;
    }

    return null;
  }

  Future<void> _runJob(
    _MetadataJob job,
  ) async {
    final music = job.music;

    try {
      final metadata =
          await _metadataService.load(
        music.source,
      );

      final enriched =
          music.copyWith(
        title:
            _shouldReplaceTitle(music)
                ? metadata.title ??
                    music.title
                : music.title,

        artist:
            _shouldReplaceArtist(music)
                ? metadata.artist ??
                    music.artist
                : music.artist,

        album: music.hasAlbum
            ? music.album
            : metadata.album,

        genre: music.hasGenre
            ? music.genre
            : metadata.genre,

        releaseYear:
            music.releaseYear ??
                metadata.year,

        lyricist:
            music.hasLyricist
                ? music.lyricist
                : metadata.lyricist,

        artworkBytes:
            music.artworkBytes ??
                metadata.artworkBytes,
      );

      _memoryCache[music.source] =
          enriched;

      if (!job.completer.isCompleted) {
        job.completer.complete(
          enriched,
        );
      }
    } catch (_) {
      if (!job.completer.isCompleted) {
        job.completer.complete(
          music,
        );
      }
    }
  }

  MusicModel _mergeWithLatest(
    MusicModel original,
    MusicModel cached,
  ) {
    return original.copyWith(
      title:
          _shouldReplaceTitle(original)
              ? cached.title
              : original.title,

      artist:
          _shouldReplaceArtist(original)
              ? cached.artist
              : original.artist,

      album: original.hasAlbum
          ? original.album
          : cached.album,

      genre: original.hasGenre
          ? original.genre
          : cached.genre,

      releaseYear:
          original.releaseYear ??
              cached.releaseYear,

      lyricist:
          original.hasLyricist
              ? original.lyricist
              : cached.lyricist,

      artworkBytes:
          original.artworkBytes ??
              cached.artworkBytes,
    );
  }

  bool _shouldReplaceTitle(
    MusicModel music,
  ) {
    final value =
        music.title.trim().toLowerCase();

    return value.isEmpty ||
        value == 'unknown track';
  }

  bool _shouldReplaceArtist(
    MusicModel music,
  ) {
    final value =
        music.artist.trim().toLowerCase();

    return value.isEmpty ||
        value == 'unknown artist';
  }

  void clearMemoryCache() {
    _memoryCache.clear();
  }
}

class _MetadataJob {
  final MusicModel music;
  final Completer<MusicModel> completer;

  const _MetadataJob({
    required this.music,
    required this.completer,
  });
}