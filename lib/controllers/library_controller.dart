import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../models/music_model.dart';
import '../services/local_music_service.dart';
import '../services/online_music_service.dart';

class LibraryController extends GetxController {
  final LocalMusicService _local = Get.find<LocalMusicService>();
  final OnlineMusicService _online = Get.find<OnlineMusicService>();

  final GetStorage _box = GetStorage();

  final onlineMusics = <MusicModel>[].obs;
  final deviceMusics = <MusicModel>[].obs;

  final onlineLoading = false.obs;
  final deviceLoading = false.obs;
  Future<void>? _onlineRefreshFuture;

  final searchText = ''.obs;

  /// Favorite music IDs
  final favoriteIds = <String>[].obs;

  /// User playlists
  final playlists = <UserPlaylist>[].obs;

  @override
  void onInit() {
    super.onInit();

    _loadFavorites();
    _loadPlaylists();

    refreshAll();
  }

  Future<void> refreshAll() async {
    await Future.wait([loadOnline(), loadDevice()]);
  }

Future<void> loadOnline() async {
  if (onlineLoading.value) return;

  onlineLoading.value = true;

  try {
    // اولویت اول: آخرین نسخه موفق ذخیره‌شده روی دستگاه
    var musics = await _online.loadCachedMusics();

    if (musics.isNotEmpty) {
      print(
        'Pejvak: Loading ${musics.length} songs from local cache.',
      );
    } else {
      // اولویت دوم: کاتالوگ همراه برنامه
      print(
        'Pejvak: Local cache unavailable. Using bundled catalog.',
      );

      musics = await _online.loadBundledMusics();
    }

    // نمایش فوری اطلاعات موجود
    if (musics.isNotEmpty) {
      onlineMusics.assignAll(musics);
    }
  } catch (e) {
    print('Pejvak: Initial catalog loading failed: $e');
  } finally {
    onlineLoading.value = false;
  }

  // دریافت نسخه جدید بدون منتظر نگه‌داشتن صفحه
  _startOnlineRefresh();
}

Future<void> _startOnlineRefresh() {
  // Avoid simultaneous refresh requests.
  if (_onlineRefreshFuture != null) {
    print('Pejvak: Refresh already in progress.');
    return _onlineRefreshFuture!;
  }

  final future = _refreshOnlineCatalog();

  _onlineRefreshFuture = future;

  return future;
}

Future<void> _refreshOnlineCatalog() async {
  if (onlineMusics.isEmpty) {
    onlineLoading.value = true;
  }

  try {
    print('Pejvak: Calling Uupload catalog service.');

    final musics = await _online.refreshOnlineMusics();

    if (musics.isNotEmpty) {
      onlineMusics.assignAll(musics);

      print(
        'Pejvak: Online catalog updated: ${musics.length} songs.',
      );
    }
  } catch (e) {
    print('Pejvak: Online refresh failed: $e');
  } finally {
    onlineLoading.value = false;
    _onlineRefreshFuture = null;

    print('Pejvak: Online refresh finished.');
  }
}




  Future<void> loadDevice() async {
    deviceLoading.value = true;

    try {
      final musics = await _local.fetchDeviceMusics();

      deviceMusics.assignAll(musics);
    } catch (_) {
      deviceMusics.clear();
    } finally {
      deviceLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // SEARCH
  // ---------------------------------------------------------------------------

  List<MusicModel> filter(List<MusicModel> source) {
    final q = searchText.value.trim().toLowerCase();

    if (q.isEmpty) {
      return source;
    }

    return source.where((music) {
      final title = music.title.toLowerCase();

      final artist = music.artist.toLowerCase();

      final album = (music.album ?? '').toLowerCase();

      final genre = (music.genre ?? '').toLowerCase();

      final year = music.releaseYear?.toString() ?? '';

      return title.contains(q) ||
          artist.contains(q) ||
          album.contains(q) ||
          genre.contains(q) ||
          year.contains(q);
    }).toList();
  }

  static final RegExp _genreSplitter = RegExp(r'[,;/|]');

  /// A music can contain more than one genre in a single value.
  static List<String> genresOf(MusicModel music) {
    final raw = music.genre?.trim() ?? '';

    if (raw.isEmpty) {
      return const [];
    }

    return raw
        .split(_genreSplitter)
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  List<MusicModel> filterByGenre(List<MusicModel> source, String genre) {
    final target = genre.trim().toLowerCase();

    if (target.isEmpty) {
      return [];
    }

    return source.where((music) {
      return genresOf(music).any((item) => item.toLowerCase() == target);
    }).toList();
  }

  List<MusicModel> filterByArtist(List<MusicModel> source, String artist) {
    final target = _normalizeArtistName(artist);

    if (target.isEmpty) {
      return [];
    }

    return source.where((music) {
      return artistNamesOf(
        music,
      ).any((name) => _normalizeArtistName(name) == target);
    }).toList();
  }

  /// Splits collaboration credits into their individual artist names.
  /// Examples:
  /// "Artist A feat. Artist B" -> ["Artist A", "Artist B"]
  /// "Artist A & Artist B"     -> ["Artist A", "Artist B"]
  static final RegExp _artistSplitter = RegExp(
    r'\s*(?:,|;|/|\||&|\+|\bfeat(?:uring)?\.?|\bft\.?|\band\b|\bwith\b|\bx\b)\s*',
    caseSensitive: false,
  );

  static List<String> artistNamesOf(MusicModel music) {
    final raw = music.artist.trim();

    if (raw.isEmpty || raw.toLowerCase() == 'unknown artist') {
      return const [];
    }

    final names = raw
        .split(_artistSplitter)
        .map((name) => name.trim())
        .where(
          (name) => name.isNotEmpty && name.toLowerCase() != 'unknown artist',
        )
        .toList();

    // Remove duplicate names in the same credit without changing display order.
    final seen = <String>{};
    return names.where((name) => seen.add(_normalizeArtistName(name))).toList();
  }

  static String _normalizeArtistName(String artist) {
    return artist.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  List<MusicModel> filterByAlbum(List<MusicModel> source, String album) {
    final target = album.trim().toLowerCase();

    if (target.isEmpty) {
      return [];
    }

    return source.where((music) {
      return music.album?.trim().toLowerCase() == target;
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // FAVORITES
  // ---------------------------------------------------------------------------

  bool isFavorite(String musicId) {
    return favoriteIds.contains(musicId);
  }

  Future<void> toggleFavorite(MusicModel music) async {
    try {
      if (favoriteIds.contains(music.id)) {
        favoriteIds.remove(music.id);
      } else {
        favoriteIds.add(music.id);
      }

      await _saveFavorites();
    } catch (_) {}
  }

  Future<void> addFavorite(MusicModel music) async {
    try {
      if (favoriteIds.contains(music.id)) {
        return;
      }

      favoriteIds.add(music.id);

      await _saveFavorites();
    } catch (_) {}
  }

  Future<void> removeFavorite(MusicModel music) async {
    try {
      favoriteIds.remove(music.id);

      await _saveFavorites();
    } catch (_) {}
  }

  List<MusicModel> get favoriteMusics {
    final musicMap = {for (final music in allMusics) music.id: music};

    return favoriteIds
        .map((id) => musicMap[id])
        .whereType<MusicModel>()
        .toList();
  }

  Future<void> reorderFavorites(int oldIndex, int newIndex) async {
    try {
      if (oldIndex < 0 ||
          newIndex < 0 ||
          oldIndex >= favoriteIds.length ||
          newIndex >= favoriteIds.length) {
        return;
      }

      final ids = favoriteIds.toList();
      final musicId = ids.removeAt(oldIndex);

      ids.insert(newIndex, musicId);

      favoriteIds.assignAll(ids);

      await _saveFavorites();
    } catch (_) {}
  }

  Future<void> reorderPlaylist(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    try {
      final playlistIndex = playlists.indexWhere(
        (playlist) => playlist.id == playlistId,
      );

      if (playlistIndex == -1) return;

      final playlist = playlists[playlistIndex];
      final ids = playlist.musicIds.toList();

      if (oldIndex < 0 ||
          newIndex < 0 ||
          oldIndex >= ids.length ||
          newIndex >= ids.length) {
        return;
      }

      final musicId = ids.removeAt(oldIndex);
      ids.insert(newIndex, musicId);

      playlists[playlistIndex] = playlist.copyWith(musicIds: ids);

      await _savePlaylists();
    } catch (e) {
      print('Playlist reorder error: $e');
    }
  }

  void _loadFavorites() {
    try {
      final saved = _box.read('favorite_music_ids');

      if (saved is List) {
        favoriteIds.assignAll(
          saved.map((item) => item.toString()).where((item) => item.isNotEmpty),
        );
      }
    } catch (_) {}
  }

  Future<void> _saveFavorites() async {
    try {
      await _box.write('favorite_music_ids', favoriteIds.toList());
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // ALL MUSIC
  // ---------------------------------------------------------------------------

  List<MusicModel> get allMusics {
    final result = <MusicModel>[];

    final ids = <String>{};

    for (final music in onlineMusics) {
      if (ids.add(music.id)) {
        result.add(music);
      }
    }

    for (final music in deviceMusics) {
      if (ids.add(music.id)) {
        result.add(music);
      }
    }

    return result;
  }

  MusicModel? findMusicById(String id) {
    try {
      return allMusics.firstWhere((music) => music.id == id);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // ARTISTS
  // ---------------------------------------------------------------------------

  List<ArtistGroup> get artists {
    final groups = <String, List<MusicModel>>{};
    final artistNames = <String, String>{};
    final musicIdsByArtist = <String, Set<String>>{};

    for (final music in onlineMusics) {
      for (final artist in artistNamesOf(music)) {
        final key = _normalizeArtistName(artist);

        if (key.isEmpty) {
          continue;
        }

        groups.putIfAbsent(key, () => []);
        artistNames.putIfAbsent(key, () => artist);
        musicIdsByArtist.putIfAbsent(key, () => <String>{});

        // A collaboration track appears under each credited artist,
        // but never more than once inside the same artist group.
        if (musicIdsByArtist[key]!.add(music.id)) {
          groups[key]!.add(music);
        }
      }
    }

    final result = groups.entries.where((entry) => entry.value.length >= 5).map(
      (entry) {
        final songs = entry.value;

        return ArtistGroup(
          name: artistNames[entry.key]!,
          musics: songs,
          coverMusic: _findBestCoverMusic(songs),
        );
      },
    ).toList();

    result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return result;
  }

  // ---------------------------------------------------------------------------
  // ALBUMS
  // ---------------------------------------------------------------------------
  List<AlbumGroup> get albums {
    final groups = <String, List<MusicModel>>{};

    for (final music in onlineMusics) {
      final album = music.album?.trim() ?? '';

      if (album.isEmpty) {
        continue;
      }

      final key = '${music.artist.toLowerCase()}::$album'.toLowerCase();

      groups.putIfAbsent(key, () => []);

      groups[key]!.add(music);
    }

    final result = groups.entries.where((entry) => entry.value.length >= 2).map(
      (entry) {
        final songs = entry.value;
        final first = songs.first;

        return AlbumGroup(
          title: first.album ?? 'Unknown album',
          artist: first.artist,
          musics: songs,
          coverMusic: _findBestCoverMusic(songs),
        );
      },
    ).toList();

    return result;
  }

  MusicModel _findBestCoverMusic(List<MusicModel> songs) {
    for (final music in songs) {
      final hasNetworkCover =
          music.coverUrl != null && music.coverUrl!.trim().isNotEmpty;

      final hasEmbeddedCover =
          music.artworkBytes != null && music.artworkBytes!.isNotEmpty;

      if (hasNetworkCover || hasEmbeddedCover) {
        return music;
      }
    }

    return songs.first;
  }

  // ---------------------------------------------------------------------------
  // PLAYLISTS
  // ---------------------------------------------------------------------------

  Future<UserPlaylist?> createPlaylist(String name) async {
    try {
      final cleanName = name.trim();

      if (cleanName.isEmpty) {
        return null;
      }

      final playlist = UserPlaylist(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: cleanName,
        musicIds: const [],
        createdAt: DateTime.now(),
      );

      playlists.add(playlist);

      await _savePlaylists();

      return playlist;
    } catch (_) {
      return null;
    }
  }

  Future<void> renamePlaylist(String playlistId, String newName) async {
    try {
      final cleanName = newName.trim();

      if (cleanName.isEmpty) {
        return;
      }

      final index = playlists.indexWhere(
        (playlist) => playlist.id == playlistId,
      );

      if (index == -1) {
        return;
      }

      playlists[index] = playlists[index].copyWith(name: cleanName);

      playlists.refresh();

      await _savePlaylists();
    } catch (_) {}
  }

  Future<void> deletePlaylist(String playlistId) async {
    try {
      playlists.removeWhere((playlist) => playlist.id == playlistId);

      await _savePlaylists();
    } catch (_) {}
  }

  Future<void> addToPlaylist(String playlistId, MusicModel music) async {
    try {
      final index = playlists.indexWhere(
        (playlist) => playlist.id == playlistId,
      );

      if (index == -1) {
        return;
      }

      final playlist = playlists[index];

      if (playlist.musicIds.contains(music.id)) {
        return;
      }

      final ids = List<String>.from(playlist.musicIds);

      ids.add(music.id);

      playlists[index] = playlist.copyWith(musicIds: ids);

      playlists.refresh();

      await _savePlaylists();
    } catch (_) {}
  }

  Future<void> removeFromPlaylist(String playlistId, MusicModel music) async {
    try {
      final index = playlists.indexWhere(
        (playlist) => playlist.id == playlistId,
      );

      if (index == -1) {
        return;
      }

      final playlist = playlists[index];

      final ids = List<String>.from(playlist.musicIds);

      ids.remove(music.id);

      playlists[index] = playlist.copyWith(musicIds: ids);

      playlists.refresh();

      await _savePlaylists();
    } catch (_) {}
  }

  List<MusicModel> playlistMusics(UserPlaylist playlist) {
    final result = <MusicModel>[];

    for (final id in playlist.musicIds) {
      final music = findMusicById(id);

      if (music != null) {
        result.add(music);
      }
    }

    return result;
  }

  void _loadPlaylists() {
    try {
      final saved = _box.read('user_playlists');

      if (saved is! List) {
        return;
      }

      final result = <UserPlaylist>[];

      for (final item in saved) {
        if (item is! Map) {
          continue;
        }

        try {
          result.add(UserPlaylist.fromJson(Map<String, dynamic>.from(item)));
        } catch (_) {}
      }

      playlists.assignAll(result);
    } catch (_) {}
  }

  Future<void> _savePlaylists() async {
    try {
      await _box.write(
        'user_playlists',
        playlists.map((playlist) => playlist.toJson()).toList(),
      );
    } catch (_) {}
  }
}

// -----------------------------------------------------------------------------
// ARTIST GROUP
// -----------------------------------------------------------------------------

class ArtistGroup {
  final String name;
  final List<MusicModel> musics;
  final MusicModel coverMusic;

  const ArtistGroup({
    required this.name,
    required this.musics,
    required this.coverMusic,
  });

  int get songCount => musics.length;
}

// -----------------------------------------------------------------------------
// ALBUM GROUP
// -----------------------------------------------------------------------------

class AlbumGroup {
  final String title;
  final String artist;

  final List<MusicModel> musics;

  final MusicModel coverMusic;

  const AlbumGroup({
    required this.title,
    required this.artist,
    required this.musics,
    required this.coverMusic,
  });

  int get songCount => musics.length;
}

// -----------------------------------------------------------------------------
// USER PLAYLIST
// -----------------------------------------------------------------------------

class UserPlaylist {
  final String id;
  final String name;

  final List<String> musicIds;

  final DateTime createdAt;

  const UserPlaylist({
    required this.id,
    required this.name,
    required this.musicIds,
    required this.createdAt,
  });

  UserPlaylist copyWith({
    String? id,
    String? name,
    List<String>? musicIds,
    DateTime? createdAt,
  }) {
    return UserPlaylist(
      id: id ?? this.id,
      name: name ?? this.name,
      musicIds: musicIds ?? this.musicIds,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'musicIds': musicIds,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserPlaylist.fromJson(Map<String, dynamic> json) {
    final rawIds = json['musicIds'];

    return UserPlaylist(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Playlist',
      musicIds: rawIds is List
          ? rawIds.map((item) => item.toString()).toList()
          : [],
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
