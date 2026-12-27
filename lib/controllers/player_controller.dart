import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music/controllers/settings_controller.dart';

import '../models/music_model.dart';
import '../services/cache_service.dart';

class PlayerController extends GetxController {
  final GetStorage _box = GetStorage();

  final CacheService cacheService = Get.find<CacheService>();

  late final AndroidEqualizer equalizer;
  late final AndroidLoudnessEnhancer loudness;
  late final AudioPlayer player;

  final queue = <MusicModel>[].obs;

  final current = Rxn<MusicModel>();

  final currentIndex = (-1).obs;

  final isPlaying = false.obs;
  final isLoading = false.obs;

  final shuffleEnabled = false.obs;

  final loopMode = LoopMode.off.obs;

  final position = Duration.zero.obs;

  final bufferedPosition = Duration.zero.obs;

  final duration = Duration.zero.obs;

  final volume = 1.0.obs;

  final speed = 1.0.obs;

  final equalizerEnabled = false.obs;

  final equalizerBands = <AndroidEqualizerBand>[].obs;

  final equalizerMinDb = 0.0.obs;

  final equalizerMaxDb = 0.0.obs;

  final loudnessDb = 0.0.obs;

  // ---------------------------------------------------------------------------
  // HISTORY
  // ---------------------------------------------------------------------------

  final playCounts = <String, int>{}.obs;

  final lastPlayedAt = <String, DateTime>{}.obs;

  String? _countedMusicId;

  /// Used so we don't call cache repeatedly when currentIndexStream
  /// emits the same song multiple times.
  String? _lastCacheRequestedId;
  int _queueVersion = 0;
  int _sourceRefreshToken = 0;
  int _lastSavedPositionSecond = -1;
  static const String _playbackStateKey = 'saved_playback_state';
  bool _isReorderingQueue = false;

  @override
  void onInit() {
    super.onInit();

    equalizer = AndroidEqualizer();

    loudness = AndroidLoudnessEnhancer();

    player = AudioPlayer(
      audioPipeline: AudioPipeline(androidAudioEffects: [equalizer, loudness]),
    );
    _loadHistory();

    _bindPlayer();

    _initializePlayback();
  }

  // ---------------------------------------------------------------------------
  // PLAYER STREAMS
  // ---------------------------------------------------------------------------

  Future<void> _initializePlayback() async {
    try {
      await _restoreSettings();
      await _restorePlaybackState();
    } catch (e) {
      // Playback restoration failed.
    }
  }

  Future<void> _savePlaybackState() async {
    try {
      if (queue.isEmpty) return;

      await _box.write(_playbackStateKey, {
        'queue': queue.map((music) => music.toJson()).toList(),
        'currentIndex': currentIndex.value,
        'position': position.value.inMilliseconds,
        'shuffle': shuffleEnabled.value,
        'loopMode': loopMode.value.name,
      });
    } catch (e) {
      // Saving playback state failed.
    }
  }

  Future<void> _restorePlaybackState() async {
    try {
      final saved = _box.read(_playbackStateKey);

      if (saved is! Map) return;

      final rawQueue = saved['queue'];

      if (rawQueue is! List || rawQueue.isEmpty) return;

      final savedQueue = <MusicModel>[];

      for (final item in rawQueue) {
        if (item is Map) {
          try {
            savedQueue.add(
              MusicModel.fromJson(Map<String, dynamic>.from(item)),
            );
          } catch (_) {}
        }
      }

      if (savedQueue.isEmpty) return;

      final savedIndex = saved['currentIndex'] is num
          ? (saved['currentIndex'] as num).toInt()
          : 0;

      final safeIndex = savedIndex.clamp(0, savedQueue.length - 1);

      final savedPosition = saved['position'] is num
          ? (saved['position'] as num).toInt()
          : 0;

      final savedShuffle = saved['shuffle'] == true;

      final savedLoop = LoopMode.values.firstWhere(
        (mode) => mode.name == saved['loopMode'],
        orElse: () => LoopMode.off,
      );

      final sources = <AudioSource>[];
      final playable = <MusicModel>[];

      for (final music in savedQueue) {
        try {
          final source = await cacheService.getPlayableSource(music);

          if (source == null || source.trim().isEmpty) {
            continue;
          }

          playable.add(music);
          sources.add(_buildAudioSource(music, source));
        } catch (_) {}
      }

      if (sources.isEmpty) return;

      var restoredIndex = playable.indexWhere(
        (music) => music.id == savedQueue[safeIndex].id,
      );

      if (restoredIndex < 0) {
        restoredIndex = 0;
      }

      queue.assignAll(playable);

      currentIndex.value = restoredIndex;
      current.value = playable[restoredIndex];

      await player.setAudioSources(
        sources,
        initialIndex: restoredIndex,
        initialPosition: Duration(milliseconds: savedPosition),
      );

      await player.setLoopMode(savedLoop);
      await player.setShuffleModeEnabled(savedShuffle);

      loopMode.value = savedLoop;
      shuffleEnabled.value = savedShuffle;

      _lastSavedPositionSecond = savedPosition ~/ 1000;

      // Deliberately do not call player.play().
    } catch (e) {
      // Restoration failed.
    }
  }

  void _bindPlayer() {
    player.playerStateStream.listen((state) {
      isPlaying.value = state.playing;

      isLoading.value =
          state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;

      if (state.processingState == ProcessingState.completed) {
        _countedMusicId = null;
      }
    });

    player.positionStream.listen((value) {
      position.value = value;

      _checkPlayCount(value);
      final second = value.inSeconds;

      if (second > 0 && second % 5 == 0 && second != _lastSavedPositionSecond) {
        _lastSavedPositionSecond = second;
        _savePlaybackState();
      }
    });

    player.bufferedPositionStream.listen((value) {
      bufferedPosition.value = value;
    });

    player.durationStream.listen((value) {
      duration.value = value ?? Duration.zero;
    });

    player.currentIndexStream.listen((index) async {
      if (_isReorderingQueue) return;
      if (index == null || index < 0 || index >= queue.length) {
        return;
      }

      currentIndex.value = index;

      final music = queue[index];

      if (current.value?.id != music.id) {
        _countedMusicId = null;
      }

      current.value = music;
      _savePlaybackState();

      _cacheCurrentMusic(music);
      await _savePlaybackState();
    });

    player.shuffleModeEnabledStream.listen((value) {
      shuffleEnabled.value = value;
    });

    player.loopModeStream.listen((value) {
      loopMode.value = value;
    });

    player.volumeStream.listen((value) {
      volume.value = value;
    });

    player.speedStream.listen((value) {
      speed.value = value;
    });
  }

  // ---------------------------------------------------------------------------
  // PLAY MUSIC
  // ---------------------------------------------------------------------------
  Future<void> playMusic(
    MusicModel music, {
    List<MusicModel>? sourceQueue,
  }) async {
    try {
      final targetQueue = sourceQueue ?? [music];

      if (targetQueue.isEmpty) {
        return;
      }

      _queueVersion++;

      var index = targetQueue.indexWhere((item) => item.id == music.id);

      if (index < 0) {
        index = 0;
      }

      queue.assignAll(targetQueue);

      currentIndex.value = index;

      current.value = targetQueue[index];

      _countedMusicId = null;

      _lastCacheRequestedId = null;

      final sources = <AudioSource>[];

      /// Only items that really have a playable source.
      /// Keeps `queue` and AudioPlayer sources in the same order/length.
      final playable = <MusicModel>[];

      for (final item in targetQueue) {
        final source = await cacheService.getPlayableSource(item);

        if (source == null || source.trim().isEmpty) {
          continue;
        }

        playable.add(item);
        sources.add(_buildAudioSource(item, source));
      }

      if (sources.isEmpty) {
        return;
      }

      var startIndex = playable.indexWhere((item) => item.id == music.id);

      if (startIndex < 0) {
        startIndex = 0;
      }

      if (playable.length != targetQueue.length) {
        queue.assignAll(playable);
      }

      currentIndex.value = startIndex;

      current.value = playable[startIndex];

      await player.setAudioSources(
        sources,
        initialIndex: startIndex,
        initialPosition: Duration.zero,
      );

      await player.play();

      _cacheCurrentMusic(playable[startIndex]);
    } catch (_) {}
  }

  /// Appends songs to the END of the current queue without interrupting
  /// playback. `queue` and AudioPlayer sources are always updated together.
  /// Returns true only if the songs were really added.
  Future<bool> appendToQueue(List<MusicModel> musics) async {
    if (musics.isEmpty || queue.isEmpty) {
      return false;
    }

    final version = _queueVersion;

    try {
      final items = <MusicModel>[];
      final sources = <AudioSource>[];

      for (final item in musics) {
        final source = await cacheService.getPlayableSource(item);

        if (source == null || source.trim().isEmpty) {
          continue;
        }

        items.add(item);
        sources.add(_buildAudioSource(item, source));
      }

      if (sources.isEmpty) {
        return false;
      }

      // playMusic replaced the queue while we were preparing -> cancel.
      if (version != _queueVersion) {
        return false;
      }

      // Queue first, so currentIndexStream never sees an index
      // that is outside of `queue`.
      queue.addAll(items);

      try {
        await player.addAudioSources(sources);
        await _savePlaybackState();
      } catch (_) {
        queue.removeRange(queue.length - items.length, queue.length);
        return false;
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        newIndex < 0 ||
        oldIndex >= queue.length ||
        newIndex >= queue.length ||
        oldIndex == newIndex) {
      return;
    }

    final reordered = queue.toList();

    final music = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, music);

    _isReorderingQueue = true;
    _queueVersion++;

    try {
      await player.moveAudioSource(oldIndex, newIndex);

      queue.assignAll(reordered);

      final index = player.currentIndex;

      if (index != null && index >= 0 && index < queue.length) {
        currentIndex.value = index;
        current.value = queue[index];
      }
      await _savePlaybackState();
    } catch (e) {
      // ترتیب داخلی فقط پس از جابه‌جایی موفق تغییر می‌کند.
    } finally {
      _isReorderingQueue = false;
    }
  }

  AudioSource _buildAudioSource(MusicModel item, String source) {
    return AudioSource.uri(
      _sourceToUri(source),
      tag: MediaItem(
        id: item.id,
        title: item.title,
        artist: item.artist,
        album: item.album,
        artUri: _getArtworkUri(item),
      ),
    );
  }

  Future<void> _refreshQueueSources() async {
    final token = ++_sourceRefreshToken;
    final version = _queueVersion;

    try {
      if (queue.isEmpty) return;

      final snapshot = queue.toList();

      final wasPlaying = player.playing;
      final savedPosition = player.position;
      final savedLoopMode = loopMode.value;
      final savedShuffle = shuffleEnabled.value;

      final currentId = current.value?.id;

      final sources = <AudioSource>[];

      for (final music in snapshot) {
        final source = await cacheService.getPlayableSource(music);

        if (source == null || source.trim().isEmpty) {
          return;
        }

        sources.add(_buildAudioSource(music, source));
      }

      // جلوگیری از اعمال صف قدیمی در صورت تغییر هم‌زمان صف
      if (token != _sourceRefreshToken ||
          version != _queueVersion ||
          snapshot.length != queue.length) {
        return;
      }

      for (var i = 0; i < snapshot.length; i++) {
        if (snapshot[i].id != queue[i].id) return;
      }

      var index = snapshot.indexWhere((music) => music.id == currentId);

      if (index < 0) {
        index = (player.currentIndex ?? currentIndex.value).clamp(
          0,
          snapshot.length - 1,
        );
      }

      await player.setAudioSources(
        sources,
        initialIndex: index,
        initialPosition: savedPosition,
      );

      await player.setLoopMode(savedLoopMode);
      await player.setShuffleModeEnabled(savedShuffle);

      currentIndex.value = index;
      current.value = snapshot[index];

      if (wasPlaying) {
        await player.play();
      }

      await _savePlaybackState();
    } catch (_) {}
  }

  Uri _sourceToUri(String source) {
    try {
      final uri = Uri.tryParse(source);

      if (uri != null && uri.hasScheme) {
        return uri;
      }

      return Uri.file(source);
    } catch (_) {
      return Uri.file(source);
    }
  }

  Uri? _getArtworkUri(MusicModel music) {
    try {
      final cover = music.coverUrl?.trim() ?? '';

      if (cover.isEmpty) {
        return null;
      }

      return Uri.tryParse(cover);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // AUTOMATIC CACHE
  // ---------------------------------------------------------------------------
  void _cacheCurrentMusic(MusicModel music) {
    try {
      final settings = Get.find<SettingsController>();

      if (!settings.autoSaveOffline.value) {
        return;
      }

      if (!music.isOnline) {
        return;
      }

      if (cacheService.isCached(music.id)) {
        return;
      }

      if (cacheService.isDownloading(music.id)) {
        return;
      }

      if (_lastCacheRequestedId == music.id) {
        return;
      }

      _lastCacheRequestedId = music.id;

      cacheService
          .cacheMusic(music)
          .then((success) async {
            if (success) {
              await _refreshQueueSources();
            } else if (!cacheService.isCached(music.id)) {
              _lastCacheRequestedId = null;
            }
          })
          .catchError((_) {
            _lastCacheRequestedId = null;
          });
    } catch (_) {}
  }

  bool isCached(MusicModel music) {
    return cacheService.isCached(music.id);
  }

  bool isDownloading(MusicModel music) {
    return cacheService.isDownloading(music.id);
  }

  double cacheProgress(MusicModel music) {
    return cacheService.progressOf(music.id);
  }

 Future<bool> downloadForOffline(MusicModel music) async {
  try {
    final success = await cacheService.cacheMusic(music);

    if (success) {
      await _refreshQueueSources();
    }

    return success;
  } catch (_) {
    return false;
  }
}

  Future<void> removeOfflineDownload(MusicModel music) async {
    try {
      await cacheService.deleteCache(music.id);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // HISTORY / PLAY COUNT
  // ---------------------------------------------------------------------------

  Future<void> _checkPlayCount(Duration currentPosition) async {
    try {
      final music = current.value;

      if (music == null) {
        return;
      }

      if (!player.playing) {
        return;
      }

      if (_countedMusicId == music.id) {
        return;
      }

      final total = duration.value;

      if (total <= Duration.zero) {
        return;
      }

      final reachedSeconds = currentPosition.inSeconds >= 10;

      final percentThreshold = (total.inMilliseconds * .20).round();

      final reachedPercent = currentPosition.inMilliseconds >= percentThreshold;

      if (!reachedSeconds && !reachedPercent) {
        return;
      }

      _countedMusicId = music.id;

      playCounts[music.id] = (playCounts[music.id] ?? 0) + 1;

      lastPlayedAt[music.id] = DateTime.now();

      await _saveHistory();
    } catch (_) {}
  }

  int getPlayCount(String musicId) {
    return playCounts[musicId] ?? 0;
  }

  DateTime? getLastPlayedAt(String musicId) {
    return lastPlayedAt[musicId];
  }

  List<MusicModel> sortByRecentlyPlayed(List<MusicModel> musics) {
    final list = List<MusicModel>.from(musics);

    list.removeWhere((music) => lastPlayedAt[music.id] == null);

    list.sort((a, b) {
      final aDate = lastPlayedAt[a.id]!;

      final bDate = lastPlayedAt[b.id]!;

      return bDate.compareTo(aDate);
    });

    return list;
  }

  List<MusicModel> sortByMostPlayed(List<MusicModel> musics) {
    final list = List<MusicModel>.from(musics);

    list.removeWhere((music) => (playCounts[music.id] ?? 0) <= 0);

    list.sort((a, b) {
      final aCount = playCounts[a.id] ?? 0;

      final bCount = playCounts[b.id] ?? 0;

      return bCount.compareTo(aCount);
    });

    return list;
  }

  void _loadHistory() {
    try {
      final counts = _box.read('music_play_counts');

      if (counts is Map) {
        for (final entry in counts.entries) {
          final value = entry.value;

          if (value is num) {
            playCounts[entry.key.toString()] = value.toInt();
          }
        }
      }

      final history = _box.read('music_last_played');

      if (history is Map) {
        for (final entry in history.entries) {
          final value = entry.value?.toString();

          if (value == null || value.isEmpty) {
            continue;
          }

          final date = DateTime.tryParse(value);

          if (date != null) {
            lastPlayedAt[entry.key.toString()] = date;
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _saveHistory() async {
    try {
      await _box.write('music_play_counts', Map<String, int>.from(playCounts));

      await _box.write(
        'music_last_played',
        lastPlayedAt.map(
          (key, value) => MapEntry(key, value.toIso8601String()),
        ),
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // BASIC CONTROLS
  // ---------------------------------------------------------------------------

  Future<void> togglePlay() async {
    try {
      if (player.playing) {
        await player.pause();
        await _savePlaybackState();
      } else {
        await player.play();
      }
    } catch (_) {}
  }

  Future<void> seek(Duration value) async {
    try {
      await player.seek(value);
    } catch (_) {}
  }

  Future<void> next() async {
    try {
      if (player.hasNext) {
        await player.seekToNext();
      }
    } catch (_) {}
  }

  Future<void> previous() async {
    try {
      if (position.value.inSeconds > 4) {
        await player.seek(Duration.zero);
      } else if (player.hasPrevious) {
        await player.seekToPrevious();
      }
    } catch (_) {}
  }

  Future<void> toggleShuffle() async {
    try {
      await player.setShuffleModeEnabled(!shuffleEnabled.value);
    } catch (_) {}
  }

  Future<void> cycleLoopMode() async {
    final next = switch (loopMode.value) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };

    try {
      await player.setLoopMode(next);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // VOLUME / SPEED
  // ---------------------------------------------------------------------------

  Future<void> setVolume(double value) async {
    try {
      final safeValue = value.clamp(0.0, 1.0);

      await player.setVolume(safeValue);

      await _box.write('player_volume', safeValue);
    } catch (_) {}
  }

  Future<void> setSpeed(double value) async {
    try {
      await player.setSpeed(value);

      await _box.write('player_speed', value);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // EQUALIZER
  // ---------------------------------------------------------------------------

  Future<void> setEqualizerEnabled(bool value) async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      await equalizer.setEnabled(value);

      equalizerEnabled.value = value;

      await _box.write('eq_enabled', value);

      if (value) {
        await refreshEqualizer();
      }
    } catch (_) {}
  }

  Future<void> refreshEqualizer() async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      final params = await equalizer.parameters;

      equalizerMinDb.value = params.minDecibels;

      equalizerMaxDb.value = params.maxDecibels;

      equalizerBands.assignAll(params.bands);
    } catch (_) {}
  }

  Future<void> setBandGain(AndroidEqualizerBand band, double gain) async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      await band.setGain(gain);

      await refreshEqualizer();
    } catch (_) {}
  }

  Future<void> setLoudness(double db) async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      await loudness.setEnabled(db > 0);

      await loudness.setTargetGain(db);

      loudnessDb.value = db;

      await _box.write('loudness_db', db);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // SETTINGS
  // ---------------------------------------------------------------------------

  Future<void> _restoreSettings() async {
    final savedVolume = (_box.read<num>('player_volume') ?? 1).toDouble();

    final savedSpeed = (_box.read<num>('player_speed') ?? 1).toDouble();

    final savedEq = _box.read<bool>('eq_enabled') ?? false;

    final savedLoudness = (_box.read<num>('loudness_db') ?? 0).toDouble();

    try {
      await player.setVolume(savedVolume);

      await player.setSpeed(savedSpeed);

      if (Platform.isAndroid) {
        await equalizer.setEnabled(savedEq);

        equalizerEnabled.value = savedEq;

        await loudness.setEnabled(savedLoudness > 0);

        await loudness.setTargetGain(savedLoudness);

        loudnessDb.value = savedLoudness;

        if (savedEq) {
          await refreshEqualizer();
        }
      }
    } catch (_) {}
  }

  @override
  void onClose() {
    player.dispose();

    super.onClose();
  }
}
