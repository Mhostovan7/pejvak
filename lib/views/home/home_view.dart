// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music/controllers/home_controller.dart';
import 'package:music/models/music_sort.dart';
import 'package:music/services/cache_service.dart';

import '../../app/routes/app_pages.dart';
import '../../controllers/library_controller.dart';
import '../../controllers/player_controller.dart';
import '../../models/music_model.dart';
import '../../widgets/artwork.dart';
import '../../widgets/mini_player.dart';

import 'package:get_storage/get_storage.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int index = 0;

  final HomeController home = Get.put(HomeController());
  final LibraryController library = Get.find<LibraryController>();
  final PlayerController player = Get.find<PlayerController>();

  void changeTab(int value) {
    if (value == index) return;

    setState(() {
      index = value;
    });
  }

  void openSearch() {
    changeTab(1);
  }

  void openLibrary() {
    changeTab(2);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: index,
        children: [
          _HomeTab(
            library: library,
            player: player,
            home: home,
            onOpenSearch: openSearch,
            onOpenLibrary: openLibrary,
          ),
          _SearchTab(library: library, player: player),
          _LibraryTab(
            library: library,
            player: player,
            onOpenSearch: openSearch,
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: index,
            onDestinationSelected: changeTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.search_rounded),
                selectedIcon: Icon(Icons.manage_search_rounded),
                label: 'Search',
              ),
              NavigationDestination(
                icon: Icon(Icons.library_music_outlined),
                selectedIcon: Icon(Icons.library_music_rounded),
                label: 'Library',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// HOME
// -----------------------------------------------------------------------------
class _HomeTab extends StatelessWidget {
  final LibraryController library;
  final PlayerController player;
  final HomeController home;

  final VoidCallback onOpenSearch;
  final VoidCallback onOpenLibrary;

  const _HomeTab({
    required this.library,
    required this.player,
    required this.home,
    required this.onOpenSearch,
    required this.onOpenLibrary,
  });

  List<_HomePlaylistGroup> _playlists(List<MusicModel> songs) {
    final groups = <String, List<MusicModel>>{};
    final displayNames = <String, String>{};

    for (final music in songs) {
      for (final rawPlaylist in music.playlists) {
        final playlist = rawPlaylist.trim();

        if (playlist.isEmpty) {
          continue;
        }

        final key = playlist.toLowerCase();

        displayNames.putIfAbsent(key, () => playlist);
        groups.putIfAbsent(key, () => <MusicModel>[]);

        if (!groups[key]!.any((item) => item.id == music.id)) {
          groups[key]!.add(music);
        }
      }
    }

    final result = groups.entries
        .where((entry) => entry.value.length >= 2)
        .map(
          (entry) => _HomePlaylistGroup(
            name: displayNames[entry.key]!,
            songs: entry.value,
          ),
        )
        .toList();

    result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return result;
  }

  String _greeting() {
    final hour = DateTime.now().hour;

    if (hour < 5) {
      return 'Good night';
    }

    if (hour < 12) {
      return 'Good morning';
    }

    if (hour < 17) {
      return 'Good afternoon';
    }

    return 'Good evening';
  }

  List<MusicModel> _unique(Iterable<MusicModel> songs) {
    final result = <MusicModel>[];
    final ids = <String>{};

    for (final music in songs) {
      if (ids.add(music.id)) {
        result.add(music);
      }
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final cache = Get.find<CacheService>();

    return Obx(() {
      final songs = library.onlineMusics.toList();

      // Featured: stable picks from HomeController.
      final featuredAll = home.featured.toList();
      final featuredMain = featuredAll.isNotEmpty ? featuredAll.first : null;
      final featuredGrid = featuredAll.skip(1).take(6).toList();

      // Recently played: only songs that really have history.
      final recent = player
          .sortByRecentlyPlayed(songs)
          .where((music) => player.lastPlayedAt.containsKey(music.id))
          .take(10)
          .toList();

      // Discover More.
      final discover = home.discoverBatch.toList();
      final discoverGenre = home.discoverGenre.value;

      // Offline library = downloaded online songs + device songs.
      final offline = _unique([...cache.cachedMusics, ...library.deviceMusics]);

      final userPlaylists = library.playlists.toList();

      final artists = library.artists.toList()
        ..sort((a, b) => b.songCount.compareTo(a.songCount));

      final favorites = library.favoriteMusics;
      final genres = home.genres.toList();
      final curated = _playlists(songs);

      final isEmpty = songs.isEmpty && offline.isEmpty;

      return RefreshIndicator(
        onRefresh: library.refreshAll,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 72,
              backgroundColor: Theme.of(
                context,
              ).scaffoldBackgroundColor.withValues(alpha: .96),
              titleSpacing: 16,
              title: Text(
                _greeting(),
                style: const TextStyle(
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Search',
                  onPressed: onOpenSearch,
                  icon: const Icon(Icons.search_rounded),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () {
                    Get.toNamed(Routes.settings);
                  },
                  icon: const Icon(Icons.settings_outlined),
                ),
                const SizedBox(width: 6),
              ],
            ),

            if (library.onlineLoading.value && isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!library.onlineLoading.value && isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _Empty(
                  onTap: library.refreshAll,
                  icon: Icons.cloud_off_rounded,
                  title: 'Nothing to play',
                  text:
                      'Your online library is empty. Check the JSON address and refresh.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 132),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ---------------- FEATURED ----------------
                    if (featuredMain != null) ...[
                      _FeaturedMusicCard(
                        music: featuredMain,
                        queue: featuredAll,
                        player: player,
                      ),
                      const SizedBox(height: 14),
                    ],

                    if (featuredGrid.isNotEmpty) ...[
                      _QuickGrid(
                        songs: featuredGrid,
                        queue: featuredAll,
                        player: player,
                      ),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- RECENTLY PLAYED ----------------
                    if (recent.isNotEmpty) ...[
                      const _SectionHeader(
                        title: 'Recently played',
                        subtitle: 'Jump back into what you were listening to',
                      ),
                      const SizedBox(height: 14),
                      _SquareRail(songs: recent, queue: recent, player: player),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- DISCOVER MORE ----------------
                    if (discover.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'Discover more',
                        subtitle: discoverGenre.isEmpty
                            ? 'Fresh picks for you'
                            : 'Fresh picks from $discoverGenre',
                        actionText: 'Play',
                        onAction: () {
                          home.playDiscover(discover.first);
                        },
                      ),
                      const SizedBox(height: 8),
                      ...discover.map((music) {
                        return _SongRow(
                          music: music,
                          queue: discover,
                          player: player,
                          onPlay: () {
                            home.playDiscover(music);
                          },
                        );
                      }),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- OFFLINE LIBRARY ----------------
                    if (offline.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'Offline library',
                        subtitle: '${offline.length} songs on this device',
                        actionText: 'Show all',
                        onAction: () {
                          Get.to(
                            () => _MusicCollectionPage(
                              title: 'Offline library',
                              songs: offline,
                              player: player,
                              offlineMode: true,
                              sortKey: 'offline',
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      _OfflineRail(songs: offline, player: player),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- YOUR PLAYLISTS ----------------
                    if (userPlaylists.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'Your playlists',
                        subtitle: '${userPlaylists.length} playlists',
                        actionText: 'Library',
                        onAction: onOpenLibrary,
                      ),
                      const SizedBox(height: 14),
                      _UserPlaylistRail(library: library, player: player),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- ARTISTS ----------------
                    if (artists.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'Artists',
                        subtitle: '${artists.length} artists',
                        actionText: 'Show all',
                        onAction: () {
                          Get.to(
                            () =>
                                _ArtistsPage(library: library, player: player),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      _ArtistRail(
                        artists: artists.take(15).toList(),
                        player: player,
                      ),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- LIKED SONGS ----------------
                    if (favorites.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'Liked songs',
                        subtitle: '${favorites.length} songs you saved',
                        actionText: 'Library',
                        onAction: onOpenLibrary,
                      ),
                      const SizedBox(height: 14),
                      _SquareRail(
                        songs: favorites.take(8).toList(),
                        queue: favorites,
                        player: player,
                      ),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- EXPLORE ----------------
                    if (genres.isNotEmpty) ...[
                      const _SectionHeader(
                        title: 'Explore',
                        subtitle: 'Browse music by genre',
                      ),
                      const SizedBox(height: 14),
                      _GenreRail(
                        genres: genres,
                        library: library,
                        onOpenSearch: onOpenSearch,
                      ),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- CURATED PLAYLISTS ----------------
                    if (curated.isNotEmpty) ...[
                      const _SectionHeader(
                        title: 'Curated playlists',
                        subtitle: 'Collections picked for every mood',
                      ),
                      const SizedBox(height: 14),
                      ...curated.map((playlist) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SectionHeader(
                                title: playlist.name,
                                subtitle: '${playlist.songs.length} tracks',
                                actionText: 'Show all',
                                onAction: () {
                                  Get.to(
                                    () => _HomePlaylistPage(
                                      playlist: playlist,
                                      player: player,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              _SquareRail(
                                songs: playlist.songs.take(8).toList(),
                                queue: playlist.songs,
                                player: player,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],

                    if (library.onlineLoading.value)
                      const Padding(
                        padding: EdgeInsets.only(top: 20, bottom: 4),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
          ],
        ),
      );
    });
  }
}

class _HomeMusicScore {
  final MusicModel music;
  final int score;

  const _HomeMusicScore({required this.music, required this.score});
}

class _HomePlaylistGroup {
  final String name;
  final List<MusicModel> songs;

  const _HomePlaylistGroup({required this.name, required this.songs});
}

class _HomePlaylistPage extends StatelessWidget {
  final _HomePlaylistGroup playlist;
  final PlayerController player;

  const _HomePlaylistPage({required this.playlist, required this.player});

  @override
  Widget build(BuildContext context) {
    final coverMusic = playlist.songs.first;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                playlist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Artwork(
                    music: coverMusic,
                    size: MediaQuery.sizeOf(context).width,
                    radius: 0,
                  ),

                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: .25),
                          Colors.black.withValues(alpha: .82),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
            sliver: SliverList.builder(
              itemCount: playlist.songs.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${playlist.songs.length} tracks',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),

                      IconButton.filled(
                        onPressed: playlist.songs.isEmpty
                            ? null
                            : () {
                                player.playMusic(
                                  playlist.songs.first,
                                  sourceQueue: playlist.songs,
                                );
                              },
                        icon: const Icon(Icons.play_arrow_rounded),
                      ),
                    ],
                  );
                }

                if (index == 1) {
                  return const SizedBox(height: 12);
                }

                final musicIndex = index - 2;

                final music = playlist.songs[musicIndex];

                return _SongRow(
                  music: music,
                  queue: playlist.songs,
                  player: player,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// FEATURED CARD
// -----------------------------------------------------------------------------
class _FeaturedMusicCard extends StatelessWidget {
  final MusicModel music;
  final List<MusicModel> queue;
  final PlayerController player;

  const _FeaturedMusicCard({
    required this.music,
    required this.queue,
    required this.player,
  });

  LibraryController get library => Get.find<LibraryController>();

  CacheService get cache => Get.find<CacheService>();

  bool get _isNew {
    final addedAt = music.addedAt;

    if (addedAt == null) {
      return false;
    }

    final difference = DateTime.now().difference(addedAt.toLocal());

    return difference.inDays <= 14;
  }

  String? _metaText() {
    final parts = <String>[];

    final album = music.album?.trim();

    if (album != null && album.isNotEmpty) {
      parts.add(album);
    }

    final genre = music.genre?.trim();

    if (genre != null &&
        genre.isNotEmpty &&
        !RegExp(r'^\d+$').hasMatch(genre)) {
      parts.add(genre);
    }

    if (music.releaseYear != null) {
      parts.add(music.releaseYear.toString());
    }

    if (parts.isEmpty) {
      return null;
    }

    return parts.take(2).join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Obx(() {
      final isFavorite = library.isFavorite(music.id);

      final isCached = cache.isCached(music.id);

      final isDownloading = cache.isDownloading(music.id);

      final progress = cache.progressOf(music.id);

      final isCurrent = player.current.value?.id == music.id;

      final isPlaying = isCurrent && player.isPlaying.value;

      final meta = _metaText();

      return Container(
        height: 232,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .13),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // -------------------------------------------------------------
              // BACKGROUND ARTWORK
              // -------------------------------------------------------------
              Positioned(
                right: -20,
                top: -25,
                bottom: -25,
                child: Transform.rotate(
                  angle: .055,
                  child: Artwork(music: music, size: 270, radius: 26),
                ),
              ),

              // -------------------------------------------------------------
              // BACKGROUND GRADIENT
              // -------------------------------------------------------------
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        scheme.primaryContainer,
                        scheme.primaryContainer.withValues(alpha: .98),
                        scheme.primaryContainer.withValues(alpha: .88),
                        scheme.primaryContainer.withValues(alpha: .40),
                        Colors.transparent,
                      ],
                      stops: const [0, .34, .52, .77, 1],
                    ),
                  ),
                ),
              ),

              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: .10),
                      ],
                    ),
                  ),
                ),
              ),

              // -------------------------------------------------------------
              // CONTENT
              // -------------------------------------------------------------
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: 220,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // -----------------------------------------------------
                      // BADGES
                      // -----------------------------------------------------
                      Wrap(
                        spacing: 7,
                        runSpacing: 6,
                        children: [
                          _badge(context, text: 'FEATURED'),

                          if (_isNew)
                            _badge(
                              context,
                              text: 'NEW',
                              icon: Icons.fiber_new_rounded,
                            ),

                          if (isCached)
                            _badge(
                              context,
                              text: 'OFFLINE',
                              icon: Icons.offline_pin_rounded,
                            ),
                        ],
                      ),

                      const Spacer(),

                      // -----------------------------------------------------
                      // TITLE
                      // -----------------------------------------------------
                      Text(
                        music.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 27,
                          height: 1.02,
                          fontWeight: FontWeight.w600,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),

                      const SizedBox(height: 7),

                      Text(
                        music.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: scheme.onPrimaryContainer.withValues(
                            alpha: .76,
                          ),
                        ),
                      ),

                      if (meta != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onPrimaryContainer.withValues(
                              alpha: .56,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // -----------------------------------------------------
                      // ACTIONS
                      // -----------------------------------------------------
                      Row(
                        children: [
                          Material(
                            color: scheme.onPrimaryContainer,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                if (isCurrent) {
                                  player.togglePlay();
                                } else {
                                  player.playMusic(music, sourceQueue: queue);
                                }
                              },
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 29,
                                  color: scheme.primaryContainer,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          Material(
                            color: scheme.onPrimaryContainer.withValues(
                              alpha: .11,
                            ),
                            borderRadius: BorderRadius.circular(30),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(30),
                              onTap: () async {
                                await library.toggleFavorite(music);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isFavorite
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      size: 18,
                                      color: scheme.onPrimaryContainer,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isFavorite ? 'Saved' : 'Save',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          if (music.isOnline)
                            SizedBox(
                              width: 42,
                              height: 42,
                              child: isDownloading
                                  ? Padding(
                                      padding: const EdgeInsets.all(9),
                                      child: CircularProgressIndicator(
                                        value: progress > 0 ? progress : null,
                                        strokeWidth: 2,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    )
                                  : IconButton(
                                      tooltip: isCached
                                          ? 'Remove offline'
                                          : 'Save offline',
                                      onPressed: () async {
                                        if (isCached) {
                                          await player.removeOfflineDownload(
                                            music,
                                          );
                                        } else {
                                          await player.downloadForOffline(
                                            music,
                                          );
                                        }
                                      },
                                      icon: Icon(
                                        isCached
                                            ? Icons.offline_pin_rounded
                                            : Icons
                                                  .download_for_offline_outlined,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _badge(BuildContext context, {required String text, IconData? icon}) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.onPrimaryContainer.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: scheme.onPrimaryContainer),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 9,
              letterSpacing: .9,
              color: scheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}
// -----------------------------------------------------------------------------
// QUICK PICKS
// -----------------------------------------------------------------------------

class _QuickGrid extends StatelessWidget {
  final List<MusicModel> songs;
  final List<MusicModel> queue;
  final PlayerController player;

  const _QuickGrid({
    required this.songs,
    required this.queue,
    required this.player,
  });

  @override
  Widget build(BuildContext context) {
    if (songs.isEmpty) {
      return const SizedBox.shrink();
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: songs.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 62,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
      ),
      itemBuilder: (context, index) {
        final music = songs[index];

        return Material(
          color: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest.withValues(alpha: .78),
          borderRadius: BorderRadius.circular(9),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              player.playMusic(music, sourceQueue: queue);
            },
            child: Row(
              children: [
                Artwork(music: music, size: 62, radius: 0),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    music.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                const SizedBox(width: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// SQUARE MUSIC RAIL
// -----------------------------------------------------------------------------

class _SquareRail extends StatelessWidget {
  final List<MusicModel> songs;
  final List<MusicModel> queue;
  final PlayerController player;

  const _SquareRail({
    required this.songs,
    required this.queue,
    required this.player,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 205,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: songs.length,
        separatorBuilder: (_, __) {
          return const SizedBox(width: 14);
        },
        itemBuilder: (context, index) {
          final music = songs[index];

          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              player.playMusic(music, sourceQueue: queue);
            },
            child: SizedBox(
              width: 146,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Artwork(music: music, size: 146, radius: 12),

                  const SizedBox(height: 9),

                  Text(
                    music.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    music.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AlbumRail extends StatelessWidget {
  final List<AlbumGroup> albums;
  final PlayerController player;

  const _AlbumRail({required this.albums, required this.player});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 222,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: albums.length,
        separatorBuilder: (_, __) {
          return const SizedBox(width: 14);
        },
        itemBuilder: (context, index) {
          final album = albums[index];

          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Get.to(() => _AlbumDetailPage(album: album, player: player));
            },
            child: SizedBox(
              width: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Artwork(music: album.coverMusic, size: 150, radius: 13),

                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: .65),
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 9),

                  Text(
                    album.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    album.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    '${album.songCount} tracks',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AlbumDetailPage extends StatelessWidget {
  final AlbumGroup album;
  final PlayerController player;

  const _AlbumDetailPage({required this.album, required this.player});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 310,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                album.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Artwork(
                    music: album.coverMusic,
                    size: MediaQuery.sizeOf(context).width,
                    radius: 0,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: .25),
                          Colors.black.withValues(alpha: .75),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  album.artist,
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  '${album.songCount} tracks',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    const Spacer(),
                    IconButton.filled(
                      onPressed: album.musics.isEmpty
                          ? null
                          : () {
                              player.playMusic(
                                album.musics.first,
                                sourceQueue: album.musics,
                              );
                            },
                      icon: const Icon(Icons.play_arrow_rounded),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                ...album.musics.map((music) {
                  return _SongRow(
                    music: music,
                    queue: album.musics,
                    player: player,
                  );
                }),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// GENRE RAIL
// -----------------------------------------------------------------------------
class _GenreRail extends StatelessWidget {
  final List<String> genres;
  final LibraryController library;
  final VoidCallback onOpenSearch;

  const _GenreRail({
    required this.genres,
    required this.library,
    required this.onOpenSearch,
  });

  static const List<Color> _colors = [
    Color(0xFF7B3FA0),
    Color(0xFF1F6F78),
    Color(0xFFAA4B42),
    Color(0xFF536D32),
    Color(0xFF375A9E),
    Color(0xFF9A5F28),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: genres.length,
        separatorBuilder: (_, __) {
          return const SizedBox(width: 10);
        },
        itemBuilder: (context, index) {
          final genre = genres[index];
          final color = _colors[index % _colors.length];

          final songs = library.filterByGenre(library.onlineMusics, genre);

          return Material(
            color: color,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: songs.isEmpty
                  ? null
                  : () {
                      final ordered = Get.find<HomeController>()
                          .genreSongsShuffled(genre);

                      Get.to(
                        () => _GenrePage(
                          genre: genre,
                          songs: ordered,
                          color: color,
                        ),
                      );
                    },
              child: SizedBox(
                width: 158,
                child: Stack(
                  children: [
                    Positioned(
                      right: -10,
                      bottom: -18,
                      child: Transform.rotate(
                        angle: -.22,
                        child: Icon(
                          Icons.album_rounded,
                          size: 76,
                          color: Colors.white.withValues(alpha: .18),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            genre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              height: 1.05,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),

                          const Spacer(),

                          Text(
                            '${songs.length} songs',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: .75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GenrePage extends StatelessWidget {
  final String genre;
  final List<MusicModel> songs;
  final Color color;

  const _GenrePage({
    required this.genre,
    required this.songs,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final player = Get.find<PlayerController>();

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(padding: const EdgeInsets.all(8), child: MiniPlayer()),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            stretch: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(genre, maxLines: 1, overflow: TextOverflow.ellipsis),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color,
                      color.withValues(alpha: .55),
                      Theme.of(context).scaffoldBackgroundColor,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -30,
                      bottom: -35,
                      child: Transform.rotate(
                        angle: -.18,
                        child: Icon(
                          Icons.album_rounded,
                          size: 190,
                          color: Colors.white.withValues(alpha: .12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
            sliver: SliverList.builder(
              itemCount: songs.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${songs.length} songs',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),

                      IconButton.filled(
                        onPressed: songs.isEmpty
                            ? null
                            : () {
                                player.playMusic(
                                  songs.first,
                                  sourceQueue: songs,
                                );
                              },
                        icon: const Icon(Icons.play_arrow_rounded),
                      ),
                    ],
                  );
                }

                if (index == 1) {
                  return const SizedBox(height: 12);
                }

                final musicIndex = index - 2;

                final music = songs[musicIndex];

                return _SongRow(music: music, queue: songs, player: player);
              },
            ),
          ),
        ],
      ),
    );
  }
} // -----------------------------------------------------------------------------

// SEARCH
// -----------------------------------------------------------------------------
enum _SearchType { all, songs, artists, albums }

class _SearchTab extends StatefulWidget {
  final LibraryController library;
  final PlayerController player;

  const _SearchTab({required this.library, required this.player});

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  late final TextEditingController _controller;

  _SearchType _type = _SearchType.all;

  LibraryController get library => widget.library;

  PlayerController get player => widget.player;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(text: library.searchText.value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _matches(String? value, String query) {
    if (value == null) {
      return false;
    }

    return value.trim().toLowerCase().contains(query);
  }

  List<MusicModel> _songResults(String query) {
    if (query.isEmpty) {
      return [];
    }

    return library.onlineMusics.where((music) {
      return _matches(music.title, query) ||
          _matches(music.artist, query) ||
          _matches(music.album, query) ||
          _matches(music.genre, query) ||
          _matches(music.releaseYear?.toString(), query) ||
          _matches(music.lyricist, query);
    }).toList();
  }

  List<ArtistGroup> _artistResults(String query) {
    if (query.isEmpty) {
      return [];
    }

    return library.artists.where((artist) {
      return _matches(artist.name, query);
    }).toList();
  }

  List<AlbumGroup> _albumResults(String query) {
    if (query.isEmpty) {
      return [];
    }

    return library.albums.where((album) {
      return _matches(album.title, query) || _matches(album.artist, query);
    }).toList();
  }

  void _clearSearch() {
    _controller.clear();
    library.searchText.value = '';
  }

  void _openArtist(ArtistGroup artist) {
    Get.to(() => _ArtistDetailPage(artist: artist, player: player));
  }

  void _openAlbum(AlbumGroup album) {
    Get.to(() => _AlbumDetailPage(album: album, player: player));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Obx(() {
        final rawQuery = library.searchText.value.trim();

        final query = rawQuery.toLowerCase();

        final searching = query.isNotEmpty;

        final songs = _songResults(query);

        final artists = _artistResults(query);

        final albums = _albumResults(query);

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const Text(
                    'Search',
                    style: TextStyle(
                      fontSize: 30,
                      height: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 20),

                  TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onChanged: (value) {
                      library.searchText.value = value;
                    },
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: searching
                          ? IconButton(
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                      hintText: 'Songs, artists, albums, genres...',
                    ),
                  ),

                  if (searching) ...[
                    const SizedBox(height: 16),

                    _SearchFilterBar(
                      selected: _type,
                      onChanged: (value) {
                        setState(() {
                          _type = value;
                        });
                      },
                    ),
                  ],

                  const SizedBox(height: 24),
                ]),
              ),
            ),

            if (!searching)
              _buildBrowse(context)
            else
              _buildResults(
                context,
                songs: songs,
                artists: artists,
                albums: albums,
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 130)),
          ],
        );
      }),
    );
  }

  Widget _buildBrowse(BuildContext context) {
    final musics = library.onlineMusics;

    final genres = <String>[];

    for (final music in musics) {
      final genre = music.genre?.trim();

      if (genre == null || genre.isEmpty || RegExp(r'^\d+$').hasMatch(genre)) {
        continue;
      }

      final exists = genres.any(
        (item) => item.toLowerCase() == genre.toLowerCase(),
      );

      if (!exists) {
        genres.add(genre);
      }

      if (genres.length >= 8) {
        break;
      }
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          const _SectionHeader(
            title: 'Browse',
            subtitle: 'Explore your music library',
          ),

          if (genres.isNotEmpty) ...[
            const SizedBox(height: 14),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: genres.map((genre) {
                return ActionChip(
                  avatar: const Icon(Icons.music_note_rounded, size: 17),
                  label: Text(genre),
                  onPressed: () {
                    _controller.text = genre;

                    _controller.selection = TextSelection.collapsed(
                      offset: genre.length,
                    );

                    library.searchText.value = genre;

                    setState(() {
                      _type = _SearchType.songs;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 30),
          ],

          const _SectionHeader(
            title: 'Recently added',
            subtitle: 'Music from your catalog',
          ),

          const SizedBox(height: 8),

          ...musics.take(8).map((music) {
            return _SongRow(music: music, queue: musics, player: player);
          }),
        ]),
      ),
    );
  }

  Widget _buildResults(
    BuildContext context, {
    required List<MusicModel> songs,
    required List<ArtistGroup> artists,
    required List<AlbumGroup> albums,
  }) {
    final total = songs.length + artists.length + albums.length;

    if (total == 0) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: 100),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off_rounded, size: 54),
                SizedBox(height: 12),
                Text('No results found', style: TextStyle(fontSize: 17)),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          if (_type == _SearchType.all || _type == _SearchType.artists)
            if (artists.isNotEmpty) ...[
              _SectionHeader(
                title: 'Artists',
                subtitle: '${artists.length} found',
              ),

              const SizedBox(height: 6),

              ...artists
                  .take(_type == _SearchType.all ? 3 : artists.length)
                  .map((artist) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ClipOval(
                        child: Artwork(
                          music: artist.coverMusic,
                          size: 52,
                          radius: 26,
                        ),
                      ),
                      title: Text(
                        artist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text('${artist.songCount} songs'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        _openArtist(artist);
                      },
                    );
                  }),

              const SizedBox(height: 24),
            ],

          if (_type == _SearchType.all || _type == _SearchType.albums)
            if (albums.isNotEmpty) ...[
              _SectionHeader(
                title: 'Albums',
                subtitle: '${albums.length} found',
              ),

              const SizedBox(height: 12),

              SizedBox(
                height: 200,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _type == _SearchType.all
                      ? albums.take(5).length
                      : albums.length,
                  separatorBuilder: (_, __) {
                    return const SizedBox(width: 14);
                  },
                  itemBuilder: (context, index) {
                    final visible = _type == _SearchType.all
                        ? albums.take(5).toList()
                        : albums;

                    final album = visible[index];

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        _openAlbum(album);
                      },
                      child: SizedBox(
                        width: 140,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Artwork(
                              music: album.coverMusic,
                              size: 140,
                              radius: 12,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              album.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              album.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 26),
            ],

          if (_type == _SearchType.all || _type == _SearchType.songs)
            if (songs.isNotEmpty) ...[
              _SectionHeader(title: 'Songs', subtitle: '${songs.length} found'),

              const SizedBox(height: 8),

              ...songs.take(_type == _SearchType.all ? 10 : songs.length).map((
                music,
              ) {
                return _SongRow(music: music, queue: songs, player: player);
              }),
            ],
        ]),
      ),
    );
  }
}

class _SearchFilterBar extends StatelessWidget {
  final _SearchType selected;
  final ValueChanged<_SearchType> onChanged;

  const _SearchFilterBar({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _chip(label: 'All', value: _SearchType.all),
          _chip(label: 'Songs', value: _SearchType.songs),
          _chip(label: 'Artists', value: _SearchType.artists),
          _chip(label: 'Albums', value: _SearchType.albums),
        ],
      ),
    );
  }

  Widget _chip({required String label, required _SearchType value}) {
    final active = selected == value;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: active,
        label: Text(label),
        onSelected: (_) {
          onChanged(value);
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// LIBRARY
// -----------------------------------------------------------------------------
class _LibraryTab extends StatefulWidget {
  final LibraryController library;
  final PlayerController player;
  final VoidCallback onOpenSearch;

  const _LibraryTab({
    required this.library,
    required this.player,
    required this.onOpenSearch,
  });

  @override
  State<_LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<_LibraryTab> {
  static const int _pageSize = 20;

  final ScrollController _scrollController = ScrollController();

  int _visibleSongCount = _pageSize;

  LibraryController get library => widget.library;

  PlayerController get player => widget.player;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();

    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;

    if (position.pixels < position.maxScrollExtent - 350) {
      return;
    }

    _loadMoreSongs();
  }

  void _loadMoreSongs() {
    final total = library.onlineMusics.length;

    if (_visibleSongCount >= total) {
      return;
    }

    setState(() {
      _visibleSongCount = (_visibleSongCount + _pageSize).clamp(0, total);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cache = Get.find<CacheService>();

    return SafeArea(
      child: Obx(() {
        final songs = library.onlineMusics;
        final favorites = library.favoriteMusics;
        final playlists = library.playlists;
        final artists = library.artists;
        final offlineSongs = cache.cachedMusics;

        // final visibleCount = _visibleSongCount.clamp(0, songs.length);

        // final visibleSongs = songs.take(visibleCount).toList();
        return CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).colorScheme.primary,
                              Theme.of(context).colorScheme.tertiary,
                            ],
                          ),
                        ),
                        child: const Icon(
                          Icons.music_note_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),

                      const SizedBox(width: 12),

                      const Expanded(
                        child: Text(
                          'Your Library',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      IconButton(
                        tooltip: 'Search',
                        onPressed: widget.onOpenSearch,
                        icon: const Icon(Icons.search_rounded),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),

                  _libraryTile(
                    context: context,
                    icon: Icons.favorite_rounded,
                    title: 'Liked Songs',
                    subtitle: '${favorites.length} songs',
                    colors: const [Color(0xFF5B3FD6), Color(0xFF8B7CFF)],

                    onTap: () {
                      _openMusicList(
                        title: 'Liked Songs',
                        songs: favorites,
                        onReorder: library.reorderFavorites,
                        sortKey: 'favorites',
                      );
                    },
                  ),

                  const SizedBox(height: 10),

                  _libraryTile(
                    context: context,
                    icon: Icons.offline_pin_rounded,
                    title: 'Offline Gallery',
                    subtitle:
                        '${offlineSongs.length} songs • '
                        '${cache.formattedCacheSize}',
                    colors: const [Color(0xFF1F7A64), Color(0xFF42B991)],
                    onTap: () {
                      _openMusicList(
                        title: 'Offline Gallery',
                        songs: offlineSongs,
                        offlineMode: true,
                        sortKey: 'offline',
                      );
                    },
                  ),

                  const SizedBox(height: 10),

                  _libraryTile(
                    context: context,
                    icon: Icons.queue_music_rounded,
                    title: 'Playlists',
                    subtitle: '${playlists.length} playlists',
                    colors: const [Color(0xFFB65E24), Color(0xFFE5914F)],
                    onTap: _openPlaylists,
                  ),

                  const SizedBox(height: 10),

                  _libraryTile(
                    context: context,
                    icon: Icons.person_rounded,
                    title: 'Artists',
                    subtitle: '${artists.length} artists',
                    colors: const [Color(0xFF3066BE), Color(0xFF6395E8)],
                    onTap: _openArtists,
                  ),

                  const SizedBox(height: 32),

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'All music',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      Text(
                        '${songs.length} tracks',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  if (songs.isEmpty)
                    _Empty(
                      onTap: library.loadOnline,
                      icon: Icons.library_music_outlined,
                      title: 'Your library is empty',
                      text: 'Refresh your online catalog to see music here.',
                    ),
                ]),
              ),
            ),

            if (songs.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
                sliver: SliverList.builder(
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    final music = songs[index];

                    return _SongRow(music: music, queue: songs, player: player);
                  },
                ),
              )
            else
              const SliverToBoxAdapter(child: SizedBox(height: 130)),
          ],
        );
      }),
    );
  }

  Widget _libraryTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors,
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons.chevron_right_rounded,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openMusicList({
    required String title,
    required List<MusicModel> songs,
    bool offlineMode = false,
    Future<void> Function(int oldIndex, int newIndex)? onReorder,
    required String sortKey,
  }) {
    Get.to(
      () => _MusicCollectionPage(
        title: title,
        songs: songs,
        player: player,
        sortKey: sortKey,
        offlineMode: offlineMode,
        onReorder: onReorder,
      ),
    );
  }

  void _openArtists() {
    Get.to(() => _ArtistsPage(library: library, player: player));
  }

  void _openPlaylists() {
    Get.to(
      () => _UserPlaylistsPage(
        library: library,
        player: player,
        onCreatePlaylist: _createPlaylist,
        onRenamePlaylist: _renamePlaylist,
        onDeletePlaylist: _deletePlaylist,
      ),
    );
  }

  Future<void> _createPlaylist() async {
    final controller = TextEditingController();

    final result = await Get.dialog<String>(
      AlertDialog(
        title: const Text('Create playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'Playlist name'),
          onSubmitted: (value) {
            Get.back(result: value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Get.back(result: controller.text);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result == null || result.trim().isEmpty) {
      return;
    }

    await library.createPlaylist(result.trim());
  }

  Future<void> _renamePlaylist(String playlistId, String oldName) async {
    final controller = TextEditingController(text: oldName);

    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: oldName.length,
    );

    final result = await Get.dialog<String>(
      AlertDialog(
        title: const Text('Rename playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) {
            Get.back(result: value);
          },
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              Get.back(result: controller.text);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == null || result.trim().isEmpty) {
      return;
    }

    await library.renamePlaylist(playlistId, result.trim());
  }

  Future<void> _deletePlaylist(String playlistId) async {
    final confirmed =
        await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Delete playlist?'),
            content: const Text(
              'The playlist will be deleted. '
              'Your music files will not be removed.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Get.back(result: false);
                },
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  Get.back(result: true);
                },
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) {
      return;
    }

    await library.deletePlaylist(playlistId);
  }
}

class _MusicCollectionPage extends StatefulWidget {
  final String title;
  final List<MusicModel> songs;
  final PlayerController player;
  final bool offlineMode;
  final Future<void> Function(int oldIndex, int newIndex)? onReorder;
  final Future<void> Function(MusicModel music)? onRemove;
  final String sortKey;

  const _MusicCollectionPage({
    required this.title,
    required this.songs,
    required this.player,
    required this.sortKey,
    this.offlineMode = false,
    this.onReorder,
    this.onRemove,
  });
  CacheService get cache => Get.find<CacheService>();

  @override
  State<_MusicCollectionPage> createState() => _MusicCollectionPageState();
}

class _MusicCollectionPageState extends State<_MusicCollectionPage> {
  late List<MusicModel> _songs;

  @override
  void initState() {
    super.initState();
    _songs = widget.songs.toList();
    _loadSortType();
  }

  final GetStorage _box = GetStorage();

  CacheService get cache => Get.find<CacheService>();

  MusicSortType _sortType = MusicSortType.manual;

  String get _sortStorageKey => 'music_sort_${widget.sortKey}';

  List<MusicModel> get _displaySongs {
    return MusicSorter.sort(
      songs: _songs,
      type: _sortType,
      cachedItems: cache.cachedItems,
    );
  }

  void _loadSortType() {
    try {
      final savedIndex = _box.read(_sortStorageKey);

      if (savedIndex is int &&
          savedIndex >= 0 &&
          savedIndex < MusicSortType.values.length) {
        _sortType = MusicSortType.values[savedIndex];
      }
    } catch (_) {}
  }

  Future<void> _changeSort(MusicSortType type) async {
    setState(() {
      _sortType = type;
    });

    try {
      await _box.write(_sortStorageKey, type.index);
    } catch (e) {
      debugPrint('Save sort error: $e');
    }
  }

  Future<void> _removeSong(MusicModel music) async {
    final callback = widget.onRemove;

    if (callback == null) return;

    try {
      await callback(music);

      if (!mounted) return;

      setState(() {
        _songs.removeWhere((item) => item.id == music.id);
      });
    } catch (e) {
      Get.snackbar(
        'Error',
        'Could not remove song',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  void didUpdateWidget(covariant _MusicCollectionPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.songs, widget.songs)) {
      _songs = widget.songs.toList();
    }
  }

  Future<void> _reorderSongs(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) {
      newIndex--;
    }

    if (oldIndex == newIndex ||
        oldIndex < 0 ||
        newIndex < 0 ||
        oldIndex >= _songs.length ||
        newIndex >= _songs.length) {
      return;
    }

    setState(() {
      final music = _songs.removeAt(oldIndex);
      _songs.insert(newIndex, music);
    });

    try {
      await widget.onReorder?.call(oldIndex, newIndex);
    } catch (e) {
      debugPrint('Reorder error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final coverMusic = _songs.isNotEmpty ? _songs.first : null;

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(padding: const EdgeInsets.all(8), child: MiniPlayer()),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 245,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      scheme.primaryContainer,
                      scheme.tertiaryContainer,
                      scheme.surface,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    if (coverMusic != null)
                      Positioned(
                        right: -30,
                        bottom: -35,
                        child: Opacity(
                          opacity: .28,
                          child: Transform.rotate(
                            angle: .08,
                            child: Artwork(
                              music: coverMusic,
                              size: 220,
                              radius: 28,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 20,
                      bottom: 60,
                      child: Icon(
                        widget.offlineMode
                            ? Icons.offline_pin_rounded
                            : Icons.library_music_rounded,
                        size: 54,
                        color: scheme.onPrimaryContainer.withValues(alpha: .8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              PopupMenuButton<MusicSortType>(
                icon: const Icon(Icons.sort),
                tooltip: 'Sort',
                initialValue: _sortType,
                onSelected: _changeSort,
                itemBuilder: (context) {
                  return MusicSortType.values.map((type) {
                    return PopupMenuItem<MusicSortType>(
                      value: type,
                      child: Row(
                        children: [
                          Expanded(child: Text(type.title)),
                          if (_sortType == type)
                            const Icon(Icons.check, size: 18),
                        ],
                      ),
                    );
                  }).toList();
                },
              ),
            ],
          ),
          if (_displaySongs.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_displaySongs.length} songs',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Shuffle',
                      onPressed: () {
                        widget.player.playMusic(
                          _displaySongs.first,
                          sourceQueue: _displaySongs,
                        );
                        widget.player.toggleShuffle();
                      },
                      icon: const Icon(Icons.shuffle_rounded),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        widget.player.playMusic(
                          _displaySongs.first,
                          sourceQueue: _displaySongs,
                        );
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Play'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_displaySongs.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  widget.offlineMode
                      ? 'No cached music yet'
                      : 'Nothing here yet',
                ),
              ),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              sliver:
                  widget.onReorder != null && _sortType == MusicSortType.manual
                  ? SliverReorderableList(
                      itemCount: _displaySongs.length,
                      onReorder: _reorderSongs,
                      itemBuilder: (context, index) {
                        final music = _displaySongs[index];

                        return ReorderableDelayedDragStartListener(
                          key: ValueKey(music.id),
                          index: index,
                          child: Material(
                            color: Colors.transparent,
                            child: _SongRow(
                              music: music,
                              queue: _displaySongs,
                              player: widget.player,
                              onRemove: _removeSong,
                            ),
                          ),
                        );
                      },
                    )
                  : SliverList.builder(
                      itemCount: _displaySongs.length,
                      itemBuilder: (context, index) {
                        final music = _displaySongs[index];

                        return Material(
                          color: Colors.transparent,
                          child: _SongRow(
                            music: music,
                            queue: _displaySongs,
                            player: widget.player,
                            onRemove: _removeSong,
                          ),
                        );
                      },
                    ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            //   SliverPadding(
            //     padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            //     sliver: widget.onReorder != null
            //         ? SliverReorderableList(
            //             itemCount: _songs.length,
            //             onReorder: _reorderSongs,
            //             itemBuilder: (context, index) {
            //               final music = _songs[index];

            //               return ReorderableDelayedDragStartListener(
            //                 key: ValueKey(music.id),
            //                 index: index,
            //                 child: Material(
            //                   color: Colors.transparent,
            //                   child: _SongRow(
            //                     music: music,
            //                     queue: _songs,
            //                     player: widget.player,
            //                     onRemove: _removeSong,
            //                   ),
            //                 ),
            //               );
            //             },
            //           )
            //         : SliverList.builder(
            //             itemCount: _songs.length,
            //             itemBuilder: (context, index) {
            //               final music = _songs[index];

            //               return Material(
            //                 color: Colors.transparent,
            //                 child: _SongRow(
            //                   music: music,
            //                   queue: _songs,
            //                   player: widget.player,
            //                   onRemove: _removeSong,
            //                 ),
            //               );
            //             },
            //           ),
            //   ),
          ],
        ],
      ),
    );
  }
}

class _ArtistsPage extends StatelessWidget {
  final LibraryController library;
  final PlayerController player;

  const _ArtistsPage({required this.library, required this.player});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(padding: EdgeInsets.all(8), child: MiniPlayer()),
      ),
      appBar: AppBar(title: const Text('Artists')),
      body: Obx(() {
        final artists = library.artists;

        if (artists.isEmpty) {
          return const Center(child: Text('No artists found'));
        }

        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
          itemCount: artists.length,
          separatorBuilder: (_, __) {
            return const Divider(height: 1, indent: 74);
          },
          itemBuilder: (context, index) {
            final artist = artists[index];

            return ListTile(
              minTileHeight: 78,
              contentPadding: EdgeInsets.zero,
              leading: Hero(
                tag: 'artist_${artist.name}',
                child: ClipOval(
                  child: Artwork(
                    music: artist.coverMusic,
                    size: 60,
                    radius: 30,
                  ),
                ),
              ),
              title: Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text('${artist.songCount} songs'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Get.to(() => _ArtistDetailPage(artist: artist, player: player));
              },
            );
          },
        );
      }),
    );
  }
}

class _ArtistDetailPage extends StatelessWidget {
  final ArtistGroup artist;
  final PlayerController player;

  const _ArtistDetailPage({required this.artist, required this.player});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(padding: EdgeInsets.all(8), child: MiniPlayer()),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 320,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'artist_${artist.name}',
                    child: Artwork(
                      music: artist.coverMusic,
                      size: MediaQuery.sizeOf(context).width,
                      radius: 0,
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: .22),
                          Colors.black.withValues(alpha: .85),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${artist.songCount} songs',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: artist.musics.isEmpty
                          ? null
                          : () {
                              player.playMusic(
                                artist.musics.first,
                                sourceQueue: artist.musics,
                              );
                            },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Play'),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                const _SectionHeader(title: 'All songs'),

                const SizedBox(height: 10),

                ...artist.musics.map(
                  (music) => _SongRow(
                    music: music,
                    queue: artist.musics,
                    player: player,
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlbumsPage extends StatelessWidget {
  final LibraryController library;
  final PlayerController player;

  const _AlbumsPage({required this.library, required this.player});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(padding: EdgeInsets.all(8), child: MiniPlayer()),
      ),
      appBar: AppBar(title: const Text('Albums')),
      body: Obx(() {
        final albums = library.albums;

        if (albums.isEmpty) {
          return const Center(child: Text('No albums found'));
        }

        return GridView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 22,
            childAspectRatio: .72,
          ),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];

            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                Get.to(() => _AlbumDetailPage(album: album, player: player));
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Artwork(music: album.coverMusic, size: 300, radius: 14),

                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withValues(alpha: .68),
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 9),

                  Text(
                    album.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    album.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    '${album.songCount} tracks',
                    style: TextStyle(
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}

class _UserPlaylistsPage extends StatelessWidget {
  final LibraryController library;
  final PlayerController player;

  final VoidCallback onCreatePlaylist;

  final void Function(String id, String name) onRenamePlaylist;

  final void Function(String id) onDeletePlaylist;

  const _UserPlaylistsPage({
    required this.library,
    required this.player,
    required this.onCreatePlaylist,
    required this.onRenamePlaylist,
    required this.onDeletePlaylist,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(padding: EdgeInsets.all(8), child: MiniPlayer()),
      ),
      appBar: AppBar(
        title: const Text('Playlists'),
        actions: [
          IconButton(
            tooltip: 'Create playlist',
            onPressed: onCreatePlaylist,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onCreatePlaylist,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New playlist'),
      ),
      body: Obx(() {
        final playlists = library.playlists;

        if (playlists.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.queue_music_rounded, size: 66),

                  const SizedBox(height: 16),

                  const Text(
                    'No playlists yet',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Create a playlist and add your favorite tracks.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 22),

                  FilledButton.icon(
                    onPressed: onCreatePlaylist,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create playlist'),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          itemCount: playlists.length,
          separatorBuilder: (_, __) {
            return const SizedBox(height: 6);
          },
          itemBuilder: (context, index) {
            final playlist = playlists[index];

            final songs = library.playlistMusics(playlist);

            return ListTile(
              minTileHeight: 76,
              contentPadding: EdgeInsets.zero,

              leading: _PlaylistArtwork(songs: songs),

              title: Text(
                playlist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),

              subtitle: Text('${songs.length} songs'),

              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'rename') {
                    onRenamePlaylist(playlist.id, playlist.name);
                  }

                  if (value == 'delete') {
                    onDeletePlaylist(playlist.id);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),

              onTap: () {
                Get.to(
                  () => _MusicCollectionPage(
                    title: playlist.name,
                    songs: songs,
                    player: player,
                    sortKey: 'playlist_${playlist.id}',
                    onRemove: (music) {
                      return library.removeFromPlaylist(playlist.id, music);
                    },
                    onReorder: (oldIndex, newIndex) {
                      return library.reorderPlaylist(
                        playlist.id,
                        oldIndex,
                        newIndex,
                      );
                    },
                  ),
                );
              },
            );
          },
        );
      }),
    );
  }
}
// -----------------------------------------------------------------------------
// SONG ROW
// -----------------------------------------------------------------------------

class _SongRow extends StatelessWidget {
  final MusicModel music;
  final List<MusicModel> queue;
  final PlayerController player;
  final VoidCallback? onPlay;
  final Future<void> Function(MusicModel music)? onRemove;

  const _SongRow({
    required this.music,
    required this.queue,
    required this.player,
    this.onPlay,
    this.onRemove,
  });

  LibraryController get library => Get.find<LibraryController>();

  CacheService get cache => Get.find<CacheService>();

  Future<void> _showOptions(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Obx(() {
          final isFavorite = library.isFavorite(music.id);

          final isCached = cache.isCached(music.id);

          final isDownloading = cache.isDownloading(music.id);

          final progress = cache.progressOf(music.id);

          return Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              4,
              18,
              24 + MediaQuery.of(sheetContext).padding.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // -----------------------------------------------------------
                // HEADER
                // -----------------------------------------------------------
                Row(
                  children: [
                    Artwork(music: music, size: 64, radius: 9),

                    const SizedBox(width: 13),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            music.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            music.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(
                                sheetContext,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                const Divider(),

                // -----------------------------------------------------------
                // PLAY
                // -----------------------------------------------------------
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.play_arrow_rounded),
                  title: const Text('Play now'),
                  onTap: () {
                    Navigator.pop(sheetContext);

                    player.playMusic(music, sourceQueue: queue);
                  },
                ),

                // -----------------------------------------------------------
                // FAVORITE
                // -----------------------------------------------------------
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFavorite
                        ? Theme.of(sheetContext).colorScheme.primary
                        : null,
                  ),
                  title: Text(
                    isFavorite
                        ? 'Remove from Liked Songs'
                        : 'Add to Liked Songs',
                  ),
                  onTap: () async {
                    try {
                      await library.toggleFavorite(music);
                    } catch (_) {}
                  },
                ),

                // -----------------------------------------------------------
                // PLAYLIST
                // -----------------------------------------------------------
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.playlist_add_rounded),
                  title: const Text('Add to playlist'),
                  onTap: () {
                    Navigator.pop(sheetContext);

                    _showPlaylistPicker(context);
                  },
                ),

                // -----------------------------------------------------------
                // REMOVE FROM PLAYLIST
                // -----------------------------------------------------------
                if (onRemove != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.playlist_remove_rounded,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Remove from this playlist',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () async {
                      Navigator.pop(sheetContext);

                      final confirmed = await Get.dialog<bool>(
                        AlertDialog(
                          title: const Text('Remove song?'),
                          content: Text(
                            'Remove "${music.title}" from this playlist?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text('Remove'),
                            ),
                          ],
                        ),
                      );

                      if (confirmed != true) return;

                      try {
                        await onRemove!(music);

                        Get.snackbar(
                          'Removed',
                          '${music.title} removed from playlist',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      } catch (_) {
                        Get.snackbar(
                          'Error',
                          'Could not remove song',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      }
                    },
                  ),

                // -----------------------------------------------------------
                // OFFLINE
                // -----------------------------------------------------------
                if (music.isOnline)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: isDownloading
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              value: progress > 0 ? progress : null,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            isCached
                                ? Icons.offline_pin_rounded
                                : Icons.download_for_offline_outlined,
                            color: isCached
                                ? Theme.of(sheetContext).colorScheme.primary
                                : null,
                          ),
                    title: Text(
                      isDownloading
                          ? 'Downloading...'
                          : isCached
                          ? 'Remove offline download'
                          : 'Make available offline',
                    ),
                    subtitle: isDownloading && progress > 0
                        ? Text('${(progress * 100).toStringAsFixed(0)}%')
                        : null,
                    onTap: isDownloading
                        ? null
                        : () async {
                            try {
                              if (isCached) {
                                await player.removeOfflineDownload(music);
                              } else {
                                await player.downloadForOffline(music);
                              }
                            } catch (_) {}
                          },
                  ),

                // -----------------------------------------------------------
                // INFO
                // -----------------------------------------------------------
                // if (music.album?.trim().isNotEmpty == true)
                //   ListTile(
                //     contentPadding: EdgeInsets.zero,
                //     leading: const Icon(Icons.album_outlined),
                //     title: const Text('Album'),
                //     subtitle: Text(
                //       music.album!,
                //       maxLines: 1,
                //       overflow: TextOverflow.ellipsis,
                //     ),
                //   ),
                if (music.genre?.trim().isNotEmpty == true)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.graphic_eq_rounded),
                    title: const Text('Genre'),
                    subtitle: Text(
                      music.genre!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                if (music.lyricist?.trim().isNotEmpty == true)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.edit_note_rounded),
                    title: const Text('Lyricist'),
                    subtitle: Text(
                      music.lyricist!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          );
        });
      },
    );
  }

  Future<void> _showPlaylistPicker(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return Obx(() {
          final playlists = library.playlists;

          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Add to playlist',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Create playlist',
                      onPressed: () {
                        Navigator.pop(sheetContext);

                        _createAndAddPlaylist(context);
                      },
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                if (playlists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Column(
                      children: [
                        const Icon(Icons.queue_music_rounded, size: 52),
                        const SizedBox(height: 12),
                        const Text(
                          'No playlists yet',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);

                            _createAndAddPlaylist(context);
                          },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Create playlist'),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: playlists.length,
                      itemBuilder: (context, index) {
                        final playlist = playlists[index];

                        final contains = playlist.musicIds.contains(music.id);

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(9),
                              color: Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                            ),
                            child: const Icon(Icons.queue_music_rounded),
                          ),
                          title: Text(
                            playlist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('${playlist.musicIds.length} songs'),
                          trailing: contains
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              : null,
                          onTap: contains
                              ? null
                              : () async {
                                  try {
                                    await library.addToPlaylist(
                                      playlist.id,
                                      music,
                                    );

                                    if (sheetContext.mounted) {
                                      Navigator.pop(sheetContext);
                                    }

                                    Get.snackbar(
                                      'Added to playlist',
                                      '${music.title} added to ${playlist.name}',
                                      snackPosition: SnackPosition.BOTTOM,
                                    );
                                  } catch (_) {}
                                },
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        });
      },
    );
  }

  Future<void> _createAndAddPlaylist(BuildContext context) async {
    final textController = TextEditingController();

    final name = await Get.dialog<String>(
      AlertDialog(
        title: const Text('Create playlist'),
        content: TextField(
          controller: textController,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'Playlist name'),
          onSubmitted: (value) {
            Get.back(result: value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Get.back(result: textController.text);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (name == null || name.trim().isEmpty) {
      return;
    }

    try {
      final playlist = await library.createPlaylist(name.trim());

      if (playlist == null) {
        return;
      }

      await library.addToPlaylist(playlist.id, music);

      Get.snackbar(
        'Playlist created',
        '${music.title} added to ${playlist.name}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isCurrent = player.current.value?.id == music.id;

      final isFavorite = library.isFavorite(music.id);

      final isCached = cache.isCached(music.id);

      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          player.playMusic(music, sourceQueue: queue);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Stack(
                children: [
                  Artwork(music: music, size: 54, radius: 8),

                  if (isCurrent && player.isPlaying.value)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.black.withValues(alpha: .35),
                        ),
                        child: const Icon(
                          Icons.graphic_eq_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      music.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: isCurrent
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (isCached) ...[
                          Icon(
                            Icons.offline_pin_rounded,
                            size: 13,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            _subtitle(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isFavorite)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.favorite_rounded,
                    size: 17,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),

              IconButton(
                tooltip: 'More options',
                onPressed: () {
                  _showOptions(context);
                },
                icon: const Icon(Icons.more_vert_rounded),
              ),
            ],
          ),
        ),
      );
    });
  }

  String _subtitle() {
    final album = music.album?.trim() ?? '';

    if (album.isEmpty) {
      return music.artist;
    }

    return music.artist;
  }
}

// -----------------------------------------------------------------------------
// SECTION HEADER
// -----------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionText;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  height: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),

              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),

        if (actionText != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(actionText!, style: const TextStyle(fontSize: 12)),
          ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// EMPTY
// -----------------------------------------------------------------------------

class _Empty extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  final String title;
  final String text;

  const _Empty({
    required this.onTap,
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 70),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            child: Icon(icon, size: 36),
          ),

          const SizedBox(height: 18),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 8),

          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 22),

          FilledButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }
}

class _PlaylistArtwork extends StatelessWidget {
  final List<MusicModel> songs;

  const _PlaylistArtwork({required this.songs});

  @override
  Widget build(BuildContext context) {
    const size = 60.0;

    if (songs.isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        child: const Icon(Icons.queue_music_rounded),
      );
    }

    if (songs.length < 4) {
      return Artwork(music: songs.first, size: size, radius: 10);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
          ),
          itemCount: 4,
          itemBuilder: (context, index) {
            return Artwork(music: songs[index], size: size / 2, radius: 0);
          },
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// OFFLINE RAIL (downloaded online songs + device songs)
// -----------------------------------------------------------------------------

class _OfflineRail extends StatelessWidget {
  final List<MusicModel> songs;
  final PlayerController player;

  const _OfflineRail({required this.songs, required this.player});

  @override
  Widget build(BuildContext context) {
    final visible = songs.take(10).toList();

    return SizedBox(
      height: 205,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final music = visible[index];

          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              player.playMusic(music, sourceQueue: songs);
            },
            child: SizedBox(
              width: 146,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Artwork(music: music, size: 146, radius: 12),
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: .62),
                          ),
                          child: Icon(
                            music.isOnline
                                ? Icons.offline_pin_rounded
                                : Icons.smartphone_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    music.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    music.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// USER PLAYLIST RAIL
// -----------------------------------------------------------------------------

class _UserPlaylistRail extends StatelessWidget {
  final LibraryController library;
  final PlayerController player;

  const _UserPlaylistRail({required this.library, required this.player});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final playlists = library.playlists.toList();

    return SizedBox(
      height: 198,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: playlists.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final playlist = playlists[index];
          final songs = library.playlistMusics(playlist);

          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Get.to(
                () => _MusicCollectionPage(
                  title: playlist.name,
                  songs: songs,
                  player: player,
                  sortKey: 'playlist_${playlist.id}',
                  onReorder: (oldIndex, newIndex) {
                    return library.reorderPlaylist(
                      playlist.id,
                      oldIndex,
                      newIndex,
                    );
                  },
                ),
              );
            },
            child: SizedBox(
              width: 146,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (songs.isEmpty)
                    Container(
                      width: 146,
                      height: 146,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: scheme.surfaceContainerHighest,
                      ),
                      child: const Icon(Icons.queue_music_rounded, size: 42),
                    )
                  else
                    Artwork(music: songs.first, size: 146, radius: 12),
                  const SizedBox(height: 9),
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${songs.length} songs',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ARTIST RAIL
// -----------------------------------------------------------------------------

class _ArtistRail extends StatelessWidget {
  final List<ArtistGroup> artists;
  final PlayerController player;

  const _ArtistRail({required this.artists, required this.player});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 152,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: artists.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final artist = artists[index];

          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Get.to(() => _ArtistDetailPage(artist: artist, player: player));
            },
            child: SizedBox(
              width: 100,
              child: Column(
                children: [
                  ClipOval(
                    child: Artwork(
                      music: artist.coverMusic,
                      size: 96,
                      radius: 48,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    artist.name,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${artist.songCount} songs',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}