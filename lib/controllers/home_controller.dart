import 'dart:math';

import 'package:get/get.dart';

import '../models/music_model.dart';
import 'library_controller.dart';
import 'player_controller.dart';

class HomeController extends GetxController {
  static const int featuredCount = 7;
  static const int discoverBatchSize = 6;

  final LibraryController _library = Get.find<LibraryController>();
  final PlayerController _player = Get.find<PlayerController>();

  final Random _random = Random();

  /// 7 stable featured songs (first = big card, next 6 = grid).
  final featured = <MusicModel>[].obs;

  /// Valid genres for the Explore rail.
  final genres = <String>[].obs;

  /// Current Discover More batch and its genre.
  final discoverBatch = <MusicModel>[].obs;
  final discoverGenre = ''.obs;

  /// Songs already suggested in the current genre cycle.
  final Set<String> _usedInCycle = <String>{};

  /// IDs that belong to the Discover queue that is being played.
  final Set<String> _discoverQueueIds = <String>{};

  bool _discoverActive = false;
  bool _advancing = false;

  DateTime _batchCreatedAt = DateTime.now();
  String _signature = '';

  final List<Worker> _workers = [];

  @override
  void onInit() {
    super.onInit();

    _rebuildCatalog();

    _workers.addAll([
      ever(_library.onlineMusics, (_) => _rebuildCatalog()),
      ever(_player.lastPlayedAt, (_) => _onHistoryChanged()),
      ever(_player.current, (_) => _onCurrentChanged()),
    ]);
  }

  @override
  void onClose() {
    for (final worker in _workers) {
      worker.dispose();
    }

    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // CATALOG
  // ---------------------------------------------------------------------------

  void _rebuildCatalog() {
    final songs = _library.onlineMusics.toList();

    final signature =
        '${songs.length}:${Object.hashAll(songs.map((m) => Object.hash(m.id, m.title, m.artist, m.featured, m.coverUrl)))}';

    // Same catalog -> keep the current picks.
    if (signature == _signature) {
      return;
    }

    _signature = signature;

    featured.assignAll(_pickFeatured(songs));
    genres.assignAll(_collectGenres(songs));

    _usedInCycle.clear();
    _discoverQueueIds.clear();
    _discoverActive = false;

    _createBatch(songs);
  }

  List<MusicModel> _pickFeatured(List<MusicModel> songs) {
    final result = <MusicModel>[];
    final ids = <String>{};

    for (final music in songs) {
      if (!music.featured) {
        continue;
      }

      if (ids.add(music.id)) {
        result.add(music);
      }

      if (result.length >= featuredCount) {
        return result;
      }
    }

    final rest = songs.where((music) => !ids.contains(music.id)).toList()
      ..shuffle(_random);

    for (final music in rest) {
      result.add(music);

      if (result.length >= featuredCount) {
        break;
      }
    }

    return result;
  }

  // ---------------------------------------------------------------------------
  // GENRES
  // ---------------------------------------------------------------------------

  static bool isValidGenre(String genre) {
    final clean = genre.trim();

    if (clean.length < 2 || clean.length > 35) {
      return false;
    }

    const ignored = <String>{
      'unknown',
      'unknown genre',
      'other',
      'none',
      'null',
      'music',
    };

    if (ignored.contains(clean.toLowerCase())) {
      return false;
    }

    // 2024 / 17 / (17)
    if (RegExp(r'^\d+$').hasMatch(clean) ||
        RegExp(r'^\(\d+\)$').hasMatch(clean)) {
      return false;
    }

    return true;
  }

  List<String> _collectGenres(List<MusicModel> songs) {
    final counts = <String, int>{};
    final names = <String, String>{};

    for (final music in songs) {
      for (final genre in LibraryController.genresOf(music)) {
        if (!isValidGenre(genre)) {
          continue;
        }

        final key = genre.toLowerCase();

        names.putIfAbsent(key, () => genre);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }

    final keys = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));

    return keys.take(12).map((key) => names[key]!).toList();
  }

  /// All songs of a genre, shuffled, with the same artist kept apart.
  List<MusicModel> genreSongsShuffled(String genre) {
    final songs = _library.filterByGenre(_library.onlineMusics, genre);

    return _spreadByArtist(songs);
  }

  List<MusicModel> _spreadByArtist(List<MusicModel> input) {
    final buckets = <String, List<MusicModel>>{};

    for (final music in input) {
      final key = music.artist.trim().toLowerCase();

      buckets.putIfAbsent(key, () => <MusicModel>[]).add(music);
    }

    for (final list in buckets.values) {
      list.shuffle(_random);
    }

    final result = <MusicModel>[];
    String? last;

    while (result.length < input.length) {
      final alive = buckets.entries.where((e) => e.value.isNotEmpty).toList();

      var candidates = alive.where((e) => e.key != last).toList();

      // Only one artist left -> repetition is unavoidable.
      if (candidates.isEmpty) {
        candidates = alive;
      }

      var maxLength = 0;

      for (final entry in candidates) {
        if (entry.value.length > maxLength) {
          maxLength = entry.value.length;
        }
      }

      final top = candidates.where((e) => e.value.length == maxLength).toList();

      final pick = top[_random.nextInt(top.length)];

      result.add(pick.value.removeLast());
      last = pick.key;
    }

    return result;
  }

  // ---------------------------------------------------------------------------
  // DISCOVER MORE
  // ---------------------------------------------------------------------------

  /// Genre with the highest total play count. Random if there is no history.
  String _pickDiscoverGenre(List<MusicModel> songs) {
    final scores = <String, int>{};
    final names = <String, String>{};

    for (final music in songs) {
      final plays = _player.getPlayCount(music.id);

      for (final genre in LibraryController.genresOf(music)) {
        if (!isValidGenre(genre)) {
          continue;
        }

        final key = genre.toLowerCase();

        names.putIfAbsent(key, () => genre);
        scores[key] = (scores[key] ?? 0) + plays;
      }
    }

    if (names.isEmpty) {
      return '';
    }

    var best = 0;
    final top = <String>[];

    scores.forEach((key, value) {
      if (value > best) {
        best = value;
        top
          ..clear()
          ..add(key);
      } else if (value == best) {
        top.add(key);
      }
    });

    return names[top[_random.nextInt(top.length)]]!;
  }

  List<MusicModel> _drawDiscover({
    required String genre,
    Set<String> exclude = const <String>{},
  }) {
    final pool = genre.isEmpty
        ? _library.onlineMusics.toList()
        : _library.filterByGenre(_library.onlineMusics, genre);

    if (pool.isEmpty) {
      return [];
    }

    final fresh = pool
        .where(
          (m) => !_usedInCycle.contains(m.id) && !exclude.contains(m.id),
        )
        .toList()
      ..shuffle(_random);

    final picked = fresh.take(discoverBatchSize).toList();

    if (picked.length >= discoverBatchSize) {
      _usedInCycle.addAll(picked.map((m) => m.id));
      return picked;
    }

    // Genre is exhausted -> start a new cycle.
    _usedInCycle.clear();

    final pickedIds = picked.map((m) => m.id).toSet();

    final refill = pool
        .where((m) => !pickedIds.contains(m.id) && !exclude.contains(m.id))
        .toList()
      ..shuffle(_random);

    final newRound = refill.take(discoverBatchSize - picked.length).toList();

    _usedInCycle.addAll(newRound.map((m) => m.id));

    return [...picked, ...newRound];
  }

  void _createBatch(List<MusicModel> songs) {
    final genre = _pickDiscoverGenre(songs);

    discoverGenre.value = genre;
    _batchCreatedAt = DateTime.now();

    discoverBatch.assignAll(_drawDiscover(genre: genre));
  }

  /// Start playing the Discover batch from [music].
  Future<void> playDiscover(MusicModel music) async {
    final batch = discoverBatch.toList();

    if (batch.isEmpty) {
      return;
    }

    _discoverQueueIds
      ..clear()
      ..addAll(batch.map((m) => m.id));

    _discoverActive = true;

    try {
      await _player.playMusic(music, sourceQueue: batch);
    } catch (_) {
      _discoverActive = false;
    }
  }

  void _onCurrentChanged() {
    final current = _player.current.value;

    if (!_discoverActive || current == null) {
      return;
    }

    // User picked something outside the Discover queue -> stop the cycle.
    if (!_discoverQueueIds.contains(current.id)) {
      _discoverActive = false;
    }
  }

  void _onHistoryChanged() {
    if (_advancing || discoverBatch.isEmpty) {
      return;
    }

    final allHeard = discoverBatch.every((music) {
      final playedAt = _player.lastPlayedAt[music.id];

      return playedAt != null && playedAt.isAfter(_batchCreatedAt);
    });

    if (allHeard) {
      _advanceBatch();
    }
  }

  Future<void> _advanceBatch() async {
    _advancing = true;

    try {
      final currentIds = discoverBatch.map((m) => m.id).toSet();
      final queueIds = _player.queue.map((m) => m.id).toSet();

      // Append only if the player is still playing OUR discover queue.
      final canAppend = _discoverActive && currentIds.every(queueIds.contains);

      if (!canAppend) {
        _discoverActive = false;
      }

      final next = _drawDiscover(
        genre: discoverGenre.value,
        exclude: currentIds,
      );

      if (next.isEmpty) {
        return;
      }

      _batchCreatedAt = DateTime.now();
      discoverBatch.assignAll(next);

           if (canAppend) {
        final added = await _player.appendToQueue(next);

        if (added) {
          _discoverQueueIds.addAll(next.map((m) => m.id));
        } else {
          _discoverActive = false;
        }
      }
    } catch (_) {
      // Keep the app alive; the next history change will retry.
    } finally {
      _advancing = false;
    }
  }
}