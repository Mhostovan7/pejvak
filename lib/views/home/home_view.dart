// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music/controllers/home_controller.dart';
import 'package:music/models/music_sort.dart';
import 'package:music/services/ad.dart';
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
    final baseTheme = Theme.of(context);
    final scheme = baseTheme.colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Theme(
        data: baseTheme.copyWith(
          scaffoldBackgroundColor: scheme.surface,
          appBarTheme: baseTheme.appBarTheme.copyWith(
            backgroundColor: scheme.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: false,
          ),
          navigationBarTheme: NavigationBarThemeData(
            height: 68,
            backgroundColor: scheme.surface.withValues(alpha: .97),
            indicatorColor: scheme.primary.withValues(alpha: .13),
            elevation: 0,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            iconTheme: WidgetStateProperty.resolveWith((states) {
              return IconThemeData(
                size: 23,
                color: states.contains(WidgetState.selected)
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
              );
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              return TextStyle(
                fontSize: 11,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: states.contains(WidgetState.selected)
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
              );
            }),
          ),
          inputDecorationTheme: baseTheme.inputDecorationTheme.copyWith(
            filled: true,
            fillColor: scheme.surfaceContainerHighest.withValues(alpha: .62),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: scheme.primary, width: 1.4),
            ),
          ),
        ),
        child: Scaffold(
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
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: .98),
              border: Border(
                top: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: .35),
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .045),
                  blurRadius: 18,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Column(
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
                      label: 'خانه',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.search_rounded),
                      selectedIcon: Icon(Icons.manage_search_rounded),
                      label: 'جست‌وجو',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.library_music_outlined),
                      selectedIcon: Icon(Icons.library_music_rounded),
                      label: 'کتابخانه',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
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
      return 'شب‌به‌خیر';
    }

    if (hour < 12) {
      return 'صبح‌به‌خیر';
    }

    if (hour < 17) {
      return 'ظهر بخیر';
    }

    return 'عصر بخیر';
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
              toolbarHeight: 82,
              backgroundColor: Theme.of(
                context,
              ).scaffoldBackgroundColor.withValues(alpha: .96),
              titleSpacing: 18,
              title: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'پژواک',
                        style: TextStyle(
                          fontSize: 25,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.primary,
                          letterSpacing: -.7,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.tertiary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_greeting()}، امروز چی گوش بدیم؟',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'جست‌وجو',
                  onPressed: onOpenSearch,
                  icon: const Icon(Icons.search_rounded),
                ),
                IconButton(
                  tooltip: 'تنظیمات',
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
                  title: 'هنوز چیزی برای پخش نیست',
                  text:
                      'فهرست آنلاین خالی است. آدرس کاتالوگ را بررسی کن و دوباره تلاش کن.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 132),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ---------------- FEATURED ----------------
                    if (featuredMain != null) ...[
                      _FeaturedMusicCard(
                        music: featuredMain,
                        queue: featuredAll,
                        player: player,
                      ),
                      const SizedBox(height: 16),
                    ],

                    if (featuredGrid.isNotEmpty) ...[
                      _QuickGrid(
                        songs: featuredGrid,
                        queue: featuredAll,
                        player: player,
                      ),
                      const SizedBox(height: 30),
                    ],

                    Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: _buildQuickAccess(
                        context,
                        library: library,
                        player: player,
                      ),
                    ),
                    //!! یک جایگاه تبلیغاتی
                    AdBox(),
                    // ---------------- CURATED PLAYLISTS ----------------
                    if (curated.isNotEmpty) ...[
                      const _SectionHeader(
                        title: 'مجموعه‌های منتخب',
                        subtitle: 'موسیقی متناسب با هر حال‌وهوا',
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
                                subtitle: '${playlist.songs.length} آهنگ',
                                actionText: 'نمایش همه',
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
                    // ---------------- EXPLORE ----------------
                    if (genres.isNotEmpty) ...[
                      const _SectionHeader(
                        title: 'کاوش موسیقی',
                        subtitle: 'بر اساس سبک موسیقی بگرد',
                      ),
                      const SizedBox(height: 14),
                      _GenreRail(
                        genres: genres,
                        library: library,
                        onOpenSearch: onOpenSearch,
                      ),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- RECENTLY PLAYED ----------------
                    if (recent.isNotEmpty) ...[
                      const _SectionHeader(
                        title: 'اخیراً پخش‌شده',
                        subtitle: 'ادامه بده از همان‌جایی که رها کردی',
                      ),
                      const SizedBox(height: 14),
                      _SquareRail(songs: recent, queue: recent, player: player),
                      const SizedBox(height: 30),
                    ],

                    //!! یک جایگاه تبلیغاتی
                    AdBox(),

                    // ---------------- DISCOVER MORE ----------------
                    if (discover.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'بیشتر کشف کن',
                        subtitle: discoverGenre.isEmpty
                            ? 'پیشنهادهای تازه برای تو'
                            : 'تازه‌های سبک $discoverGenre',
                        actionText: 'پخش',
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


                    // ---------------- LIKED SONGS ----------------
                    if (favorites.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'آهنگ‌های پسندیده',
                        subtitle: '${favorites.length} آهنگ ذخیره‌شده',
                        actionText: 'کتابخانه',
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

                    // ---------------- YOUR PLAYLISTS ----------------
                    if (userPlaylists.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'فهرست‌های تو',
                        subtitle: '${userPlaylists.length} فهرست پخش',
                        actionText: 'کتابخانه',
                        onAction: onOpenLibrary,
                      ),
                      const SizedBox(height: 14),
                      _UserPlaylistRail(library: library, player: player),
                      const SizedBox(height: 30),
                    ],

                    // ---------------- ARTISTS ----------------
                    if (artists.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'هنرمندان',
                        subtitle: '${artists.length} هنرمند',
                        actionText: 'نمایش همه',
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
                    
                    // ---------------- OFFLINE LIBRARY ----------------
                    if (offline.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'موسیقی آفلاین',
                        subtitle: '${offline.length} آهنگ روی این دستگاه',
                        actionText: 'نمایش همه',
                        onAction: () {
                          Get.to(
                            () => _MusicCollectionPage(
                              title: 'موسیقی آفلاین',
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
                          '${playlist.songs.length} آهنگ',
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

Widget _buildQuickAccess(
  BuildContext context, {
  required LibraryController library,
  required PlayerController player,
}) {
  final scheme = Theme.of(context).colorScheme;

  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        Expanded(
          child: _QuickAccessItem(
            title: 'علاقه‌مندی‌ها',
            icon: Icons.favorite_rounded,
            color: scheme.error,
            onTap: () {
              Get.to(
                () => _MusicCollectionPage(
                  title: 'آهنگ‌های پسندیده',
                  songs: library.favoriteMusics.toList(),
                  player: player,
                  sortKey: 'favorites',
                  onReorder: library.reorderFavorites,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickAccessItem(
            title: 'پلی‌لیست‌ها',
            icon: Icons.queue_music_rounded,
            color: scheme.primary,
            onTap: () {
              Get.to(
                () => _UserPlaylistsPage(
                  library: library,
                  player: player,
                  onCreatePlaylist: () {
                    _createPlaylistFromQuickAccess(library);
                  },
                  onRenamePlaylist: (id, name) {
                    _renamePlaylistFromQuickAccess(library, id, name);
                  },
                  onDeletePlaylist: (id) {
                    _deletePlaylistFromQuickAccess(library, id);
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickAccessItem(
            title: 'موسیقی گوشی',
            icon: Icons.phone_android_rounded,
            color: scheme.tertiary,
            onTap: () {
              if (library.deviceLoading.value) {
                Get.snackbar(
                  'موسیقی‌های گوشی',
                  'در حال اسکن موسیقی‌های دستگاه هستیم.',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }

              Get.to(
                () => _DeviceMusicPage(
                  songs: library.deviceMusics.toList(),
                  player: player,
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

Future<void> _createPlaylistFromQuickAccess(LibraryController library) async {
  final controller = TextEditingController();

  try {
    final result = await Get.dialog<String>(
      AlertDialog(
        title: const Text('ساخت فهرست پخش'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'نام فهرست پخش'),
          onSubmitted: (value) {
            Get.back(result: value);
          },
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('لغو')),
          FilledButton(
            onPressed: () => Get.back(result: controller.text),
            child: const Text('ساختن'),
          ),
        ],
      ),
    );

    if (result == null || result.trim().isEmpty) return;

    await library.createPlaylist(result.trim());
  } finally {
    controller.dispose();
  }
}

Future<void> _renamePlaylistFromQuickAccess(
  LibraryController library,
  String playlistId,
  String oldName,
) async {
  final controller = TextEditingController(text: oldName);

  controller.selection = TextSelection(
    baseOffset: 0,
    extentOffset: oldName.length,
  );

  try {
    final result = await Get.dialog<String>(
      AlertDialog(
        title: const Text('تغییر نام فهرست'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Get.back(result: value),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('لغو')),
          FilledButton(
            onPressed: () => Get.back(result: controller.text),
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );

    if (result == null || result.trim().isEmpty) return;

    await library.renamePlaylist(playlistId, result.trim());
  } finally {
    controller.dispose();
  }
}

Future<void> _deletePlaylistFromQuickAccess(
  LibraryController library,
  String playlistId,
) async {
  final confirmed =
      await Get.dialog<bool>(
        AlertDialog(
          title: const Text('فهرست پخش حذف شود؟'),
          content: const Text(
            'این فهرست پخش حذف می‌شود. فایل‌های موسیقی حذف نخواهند شد.',
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('لغو'),
            ),
            FilledButton(
              onPressed: () => Get.back(result: true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ) ??
      false;

  if (!confirmed) return;

  await library.deletePlaylist(playlistId);
}

// -----------------------------------------------------------------------------
// QUICK ACCESS ITEM
// -----------------------------------------------------------------------------

class _QuickAccessItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _QuickAccessItem({
    required this.title,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 88,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: .35),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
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
    if (addedAt == null) return false;
    final age = DateTime.now().difference(addedAt.toLocal());
    return !age.isNegative && age.inDays <= 14;
  }

  String? _metaText() {
    final parts = <String>[];
    final album = music.album?.trim();
    if (album != null && album.isNotEmpty) parts.add(album);

    final genre = music.genre?.trim();
    if (genre != null &&
        genre.isNotEmpty &&
        !RegExp(r'^\d+$').hasMatch(genre)) {
      parts.add(genre);
    }

    if (music.releaseYear != null) {
      parts.add(music.releaseYear.toString());
    }
    return parts.isEmpty ? null : parts.take(2).join('  •  ');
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
        height: 282,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: .18),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: -42,
              top: -18,
              bottom: -18,
              child: Transform.rotate(
                angle: -.07,
                child: Artwork(music: music, size: 300, radius: 28),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    scheme.primaryContainer,
                    scheme.primaryContainer.withValues(alpha: .98),
                    scheme.primaryContainer.withValues(alpha: .86),
                    scheme.primaryContainer.withValues(alpha: .38),
                    Colors.transparent,
                  ],
                  stops: const [0, .34, .57, .82, 1],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: .18),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: SizedBox(
                width: 250,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _badge(
                          context,
                          text: 'انتخاب پژواک',
                          icon: Icons.auto_awesome_rounded,
                        ),
                        if (_isNew)
                          _badge(
                            context,
                            text: 'تازه',
                            icon: Icons.fiber_new_rounded,
                          ),
                        if (isCached)
                          _badge(
                            context,
                            text: 'آفلاین',
                            icon: Icons.offline_pin_rounded,
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      music.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 27,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimaryContainer,
                        letterSpacing: -.5,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      music.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: scheme.onPrimaryContainer.withValues(alpha: .78),
                      ),
                    ),
                    if (meta != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onPrimaryContainer.withValues(
                            alpha: .62,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 17),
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
                              width: 48,
                              height: 48,
                              child: Icon(
                                isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 30,
                                color: scheme.primaryContainer,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _roundAction(
                          context,
                          icon: isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          selected: isFavorite,
                          tooltip: isFavorite
                              ? 'حذف از پسندیده‌ها'
                              : 'افزودن به پسندیده‌ها',
                          onTap: () async {
                            await library.toggleFavorite(music);
                          },
                        ),
                        if (music.isOnline) ...[
                          const SizedBox(width: 8),
                          if (isDownloading)
                            SizedBox(
                              width: 42,
                              height: 42,
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                  value: progress > 0 ? progress : null,
                                  strokeWidth: 2,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            )
                          else
                            _roundAction(
                              context,
                              icon: isCached
                                  ? Icons.offline_pin_rounded
                                  : Icons.download_for_offline_outlined,
                              selected: isCached,
                              tooltip: isCached
                                  ? 'حذف نسخه آفلاین'
                                  : 'ذخیره برای پخش آفلاین',
                              onTap: () async {
                                if (isCached) {
                                  await player.removeOfflineDownload(music);
                                } else {
                                  await player.downloadForOffline(music);
                                }
                              },
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _roundAction(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.onPrimaryContainer.withValues(alpha: .13),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              size: 20,
              color: selected ? scheme.error : scheme.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(BuildContext context, {required String text, IconData? icon}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.onPrimaryContainer.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: scheme.onPrimaryContainer.withValues(alpha: .08),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: scheme.onPrimaryContainer),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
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
    if (songs.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: songs.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 76,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) {
        final music = songs[index];

        return Material(
          color: scheme.surfaceContainerHighest.withValues(alpha: .72),
          borderRadius: BorderRadius.circular(17),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => player.playMusic(music, sourceQueue: queue),
            child: Row(
              children: [
                Artwork(music: music, size: 76, radius: 0),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    music.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 7, end: 10),
                  child: Icon(
                    Icons.play_circle_fill_rounded,
                    color: scheme.primary,
                    size: 25,
                  ),
                ),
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
      height: 213,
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
              width: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Artwork(music: music, size: 150, radius: 16),
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          width: 31,
                          height: 31,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .58),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .22),
                            ),
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 21,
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
                    '${album.songCount} آهنگ',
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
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
                    '${album.songCount} آهنگ',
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
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// GENRE RAIL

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
    Color(0xFF7542A3),
    Color(0xFF187C82),
    Color(0xFFB34F46),
    Color(0xFF637D35),
    Color(0xFF3D65AA),
    Color(0xFFAA692F),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 154,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        itemCount: genres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 13),
        itemBuilder: (context, index) {
          final genre = genres[index];
          final color = _colors[index % _colors.length];
          final songs = library.filterByGenre(library.onlineMusics, genre);

          return Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(23),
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
              child: Ink(
                width: 218,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      Color.lerp(color, Colors.white, .13)!,
                      color,
                      Color.lerp(color, Colors.black, .22)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .13),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: .20),
                      blurRadius: 13,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -24,
                      bottom: -34,
                      child: Transform.rotate(
                        angle: -.28,
                        child: Icon(
                          Icons.album_rounded,
                          size: 150,
                          color: Colors.white.withValues(alpha: .12),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 24,
                      top: 24,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .10),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(17),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .17),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.graphic_eq_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.arrow_outward_rounded,
                                color: Colors.white.withValues(alpha: .75),
                                size: 19,
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            genre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 21,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.music_note_rounded,
                                size: 14,
                                color: Colors.white.withValues(alpha: .8),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${songs.length} آهنگ',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: .85),
                                ),
                              ),
                            ],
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

class _GenrePage extends StatefulWidget {
  final String genre;
  final List<MusicModel> songs;
  final Color color;

  const _GenrePage({
    required this.genre,
    required this.songs,
    required this.color,
  });

  @override
  State<_GenrePage> createState() => _GenrePageState();
}

class _GenrePageState extends State<_GenrePage> {
  static const int _pageSize = 20;

  int _visibleCount = _pageSize;

  PlayerController get player => Get.find<PlayerController>();

  List<MusicModel> get _visibleSongs {
    return widget.songs.take(_visibleCount).toList();
  }

  int get _remainingCount {
    return widget.songs.length - _visibleCount;
  }

  void _loadMore() {
    setState(() {
      _visibleCount += _pageSize;
    });
  }

  void _playAll() {
    if (widget.songs.isEmpty) return;

    player.playMusic(widget.songs.first, sourceQueue: widget.songs);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visibleSongs = _visibleSongs;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        bottomNavigationBar: SafeArea(
          child: Padding(padding: const EdgeInsets.all(8), child: MiniPlayer()),
        ),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              expandedHeight: 205,
              pinned: true,
              stretch: true,
              backgroundColor: widget.color,
              foregroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,

              title: Text(
                widget.genre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),

              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    // پس‌زمینه اصلی
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            Color.lerp(widget.color, Colors.black, .08)!,
                            Color.lerp(widget.color, Colors.black, .28)!,
                            Color.lerp(widget.color, Colors.black, .58)!,
                          ],
                        ),
                      ),
                    ),

                    // المان‌های تزئینی
                    Positioned(
                      top: -105,
                      left: -65,
                      child: Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: .055),
                        ),
                      ),
                    ),

                    Positioned(
                      top: 20,
                      left: 80,
                      child: Container(
                        width: 105,
                        height: 105,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .09),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),

                    Positioned(
                      right: -85,
                      bottom: -125,
                      child: Container(
                        width: 270,
                        height: 270,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .08),
                            width: 32,
                          ),
                        ),
                      ),
                    ),

                    // محتوای اصلی هدر
                    Positioned(
                      right: 22,
                      left: 22,
                      bottom: 22,
                      child: Row(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .13),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .2),
                              ),
                            ),
                            child: const Icon(
                              Icons.graphic_eq_rounded,
                              color: Colors.white,
                              size: 37,
                            ),
                          ),

                          const SizedBox(width: 15),

                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'مجموعه موسیقی',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: .75),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                const Text(
                                  'برای حال و هوای تو',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${widget.songs.length} آهنگ در این سبک',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: .7),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 8),

                          Icon(
                            Icons.album_rounded,
                            size: 42,
                            color: Colors.white.withValues(alpha: .16),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // اطلاعات و دکمه پخش
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${widget.songs.length} آهنگ',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: widget.songs.isEmpty ? null : _playAll,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('پخش همه'),
                    ),
                  ],
                ),
              ),
            ),

            // گرید دو ستونه آهنگ‌ها
            if (visibleSongs.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final music = visibleSongs[index];

                    return _GenreSongCard(
                      music: music,
                      queue: widget.songs,
                      player: player,
                    );
                  }, childCount: visibleSongs.length),
                ),
              ),

            // نمایش ۲۰ آهنگ بعدی
            if (_remainingCount > 0)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 35),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: Column(
                      children: [
                        Text(
                          '$_remainingCount آهنگ باقی مانده',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _loadMore,
                            icon: const Icon(Icons.expand_more_rounded),
                            label: Text(
                              'نمایش ${_remainingCount > _pageSize ? _pageSize : _remainingCount} آهنگ بعدی',
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (widget.songs.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: Text('آهنگی در این سبک وجود ندارد')),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// GENRE SONG CARD
// -----------------------------------------------------------------------------

class _GenreSongCard extends StatelessWidget {
  final MusicModel music;
  final List<MusicModel> queue;
  final PlayerController player;

  const _GenreSongCard({
    required this.music,
    required this.queue,
    required this.player,
  });

  Widget _placeholder(ColorScheme scheme) {
    return Container(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          size: 48,
          color: scheme.onSurfaceVariant.withValues(alpha: .45),
        ),
      ),
    );
  }

  Widget _artwork(ColorScheme scheme) {
    final bytes = music.artworkBytes;

    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(scheme),
      );
    }

    final url = music.coverUrl?.trim();

    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(scheme),
      );
    }

    return _placeholder(scheme);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          player.playMusic(music, sourceQueue: queue);
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            _artwork(scheme),

            // سایه برای خوانایی عنوان و خواننده
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xB9000000),
                    Color(0xE6000000),
                  ],
                  stops: [0, .35, .72, 1],
                ),
              ),
            ),

            // دکمه پخش
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .35),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
            ),

            // عنوان و نام خواننده
            Positioned(
              right: 12,
              left: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    music.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    music.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
                    'جست‌وجو',
                    style: TextStyle(
                      fontSize: 30,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.6,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'اسم آهنگ، خواننده یا آلبوم را بنویس',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                      hintText: 'نام آهنگ، هنرمند، آلبوم یا سبک...',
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
            title: 'مرور موسیقی',
            subtitle: 'در میان دنیای موسیقی بگرد',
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
          AdBox(),
          const _SectionHeader(
            title: 'تازه‌اضافه‌شده‌ها',
            subtitle: 'آهنگ‌های تازه کاتالوگ',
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
                Text('نتیجه‌ای پیدا نشد', style: TextStyle(fontSize: 17)),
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
                title: 'هنرمندان',
                subtitle: '${artists.length} مورد',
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
                      subtitle: Text('${artist.songCount} آهنگ'),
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
                title: 'آلبوم‌ها',
                subtitle: '${albums.length} مورد',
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
              _SectionHeader(
                title: 'آهنگ‌ها',
                subtitle: '${songs.length} مورد',
              ),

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
          _chip(label: 'همه', value: _SearchType.all),
          _chip(label: 'آهنگ‌ها', value: _SearchType.songs),
          _chip(label: 'هنرمندان', value: _SearchType.artists),
          _chip(label: 'آلبوم‌ها', value: _SearchType.albums),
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
        // final songs = library.allMusics;
        final deviceSongs = library.deviceMusics;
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
                          'کتابخانه موسیقی',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      IconButton(
                        tooltip: 'جست‌وجو',
                        onPressed: widget.onOpenSearch,
                        icon: const Icon(Icons.search_rounded),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),

                  _libraryTile(
                    context: context,
                    icon: Icons.favorite_rounded,
                    title: 'آهنگ‌های پسندیده',
                    subtitle: '${favorites.length} آهنگ',
                    colors: const [Color(0xFF5B3FD6), Color(0xFF8B7CFF)],

                    onTap: () {
                      _openMusicList(
                        title: 'آهنگ‌های پسندیده',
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
                    title: 'گالری آفلاین',
                    subtitle:
                        '${offlineSongs.length} آهنگ • '
                        '${cache.formattedCacheSize}',
                    colors: const [Color(0xFF1F7A64), Color(0xFF42B991)],
                    onTap: () {
                      _openMusicList(
                        title: 'گالری آفلاین',
                        songs: offlineSongs,
                        offlineMode: true,
                        sortKey: 'offline',
                      );
                    },
                  ),
                  AdBox(),
                  const SizedBox(height: 10),

                  _libraryTile(
                    context: context,
                    icon: Icons.phone_android_rounded,
                    title: 'موسیقی‌های گوشی',
                    subtitle: library.deviceLoading.value
                        ? 'در حال اسکن موسیقی‌ها...'
                        : '${deviceSongs.length} آهنگ',
                    colors: const [Color(0xFF355C7D), Color(0xFF6C8EBF)],
                    onTap: () {
                      if (library.deviceLoading.value) return;

                      Get.to(
                        () => _DeviceMusicPage(
                          songs: deviceSongs,
                          player: player,
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 10),

                  _libraryTile(
                    context: context,
                    icon: Icons.queue_music_rounded,
                    title: 'فهرست‌های پخش',
                    subtitle: '${playlists.length} فهرست پخش',
                    colors: const [Color(0xFFB65E24), Color(0xFFE5914F)],
                    onTap: _openPlaylists,
                  ),
                  const SizedBox(height: 10),

                  _libraryTile(
                    context: context,
                    icon: Icons.person_rounded,
                    title: 'هنرمندان',
                    subtitle: '${artists.length} هنرمند',
                    colors: const [Color(0xFF3066BE), Color(0xFF6395E8)],
                    onTap: _openArtists,
                  ),

                  const SizedBox(height: 32),

                  // Row(
                  //   children: [
                  //     const Expanded(
                  //       child: Text(
                  //         'همه آهنگ‌ها',
                  //         style: TextStyle(
                  //           fontSize: 21,
                  //           fontWeight: FontWeight.w600,
                  //         ),
                  //       ),
                  //     ),

                  //     Text(
                  //       '${songs.length} آهنگ',
                  //       style: TextStyle(
                  //         fontSize: 12,
                  //         color: Theme.of(context).colorScheme.onSurfaceVariant,
                  //       ),
                  //     ),
                  //   ],
                  // ),

                  // const SizedBox(height: 12),

                  // if (songs.isEmpty)
                  //   _Empty(
                  //     onTap: library.loadOnline,
                  //     icon: Icons.library_music_outlined,
                  //     title: 'کتابخانه‌ات خالی است',
                  //     text:
                  //         'کاتالوگ آنلاین را تازه‌سازی کن تا آهنگ‌ها اینجا نمایش داده شوند.',
                  //   ),
                ]),
              ),
            ),

            // if (songs.isNotEmpty)
            //   SliverPadding(
            //     padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
            //     sliver: SliverList.builder(
            //       itemCount: songs.length,
            //       itemBuilder: (context, index) {
            //         final music = songs[index];

            //         return _SongRow(music: music, queue: songs, player: player);
            //       },
            //     ),
            //   )
            // else
            //   const SliverToBoxAdapter(child: SizedBox(height: 130)),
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
        title: const Text('ساخت فهرست پخش'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'نام فهرست پخش'),
          onSubmitted: (value) {
            Get.back(result: value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
            },
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () {
              Get.back(result: controller.text);
            },
            child: const Text('ساختن'),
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
        title: const Text('تغییر نام فهرست'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) {
            Get.back(result: value);
          },
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('لغو')),
          FilledButton(
            onPressed: () {
              Get.back(result: controller.text);
            },
            child: const Text('پسندیدن'),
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
            title: const Text('فهرست پخش حذف شود؟'),
            content: const Text(
              'این فهرست پخش حذف می‌شود. '
              'فایل‌های موسیقی حذف نخواهند شد.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Get.back(result: false);
                },
                child: const Text('لغو'),
              ),
              FilledButton(
                onPressed: () {
                  Get.back(result: true);
                },
                child: const Text('حذف'),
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

class _DeviceMusicPage extends StatefulWidget {
  final List<MusicModel> songs;
  final PlayerController player;

  const _DeviceMusicPage({required this.songs, required this.player});

  @override
  State<_DeviceMusicPage> createState() => _DeviceMusicPageState();
}

class _DeviceMusicPageState extends State<_DeviceMusicPage> {
  final GetStorage _box = GetStorage();
  final TextEditingController _searchController = TextEditingController();

  String _currentPath = '';
  String _searchQuery = '';

  MusicSortType _sortType = MusicSortType.manual;

  CacheService get cache => Get.find<CacheService>();

  String _pathOf(MusicModel music) {
    return (music.folderPath ?? '')
        .replaceAll('\\', '/')
        .split('/')
        .where((part) => part.isNotEmpty)
        .join('/');
  }

  String _normalizeSearch(String value) {
    return value
        .toLowerCase()
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('\u200c', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool get _hasSearchQuery => _searchQuery.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadSortType();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadSortType() {
    try {
      final saved = _box.read('music_sort_device');

      if (saved is int && saved >= 0 && saved < MusicSortType.values.length) {
        _sortType = MusicSortType.values[saved];
      }
    } catch (_) {}
  }

  Future<void> _changeSort(MusicSortType type) async {
    setState(() {
      _sortType = type;
    });

    try {
      await _box.write('music_sort_device', type.index);
    } catch (e) {
      debugPrint('Device music sort error: $e');
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _searchQuery = '';
  }

  // آهنگ‌های مستقیماً داخل پوشه فعلی
  List<MusicModel> get _currentSongs {
    return widget.songs
        .where((music) => _pathOf(music) == _currentPath)
        .toList();
  }

  // پوشه‌های مستقیم داخل مسیر فعلی
  List<String> get _childFolders {
    final folders = <String>{};

    final prefix = _currentPath.isEmpty ? '' : '$_currentPath/';

    for (final music in widget.songs) {
      final path = _pathOf(music);

      if (path.isEmpty || !path.startsWith(prefix)) {
        continue;
      }

      final remaining = path.substring(prefix.length);

      if (remaining.isEmpty) continue;

      final segment = remaining.split('/').first;

      if (segment.isEmpty) continue;

      final folderPath = _currentPath.isEmpty
          ? segment
          : '$_currentPath/$segment';

      folders.add(folderPath);
    }

    return folders.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  // تعداد تمام آهنگ‌های موجود در یک پوشه و زیرپوشه‌هایش
  int _folderSongCount(String folderPath) {
    return widget.songs.where((music) {
      final path = _pathOf(music);

      return path == folderPath || path.startsWith('$folderPath/');
    }).length;
  }

  List<MusicModel> get _displaySongs {
    return MusicSorter.sort(
      songs: _currentSongs,
      type: _sortType,
      cachedItems: cache.cachedItems,
    );
  }

  // محدوده جستجو: در ریشه کل گوشی، داخل پوشه همان پوشه و زیرپوشه‌ها
  List<MusicModel> get _searchScope {
    if (_currentPath.isEmpty) {
      return widget.songs;
    }

    final prefix = '$_currentPath/';

    return widget.songs.where((music) {
      final path = _pathOf(music);

      return path == _currentPath || path.startsWith(prefix);
    }).toList();
  }

  bool _matchesMusic(MusicModel music) {
    final query = _normalizeSearch(_searchQuery);

    if (query.isEmpty) return true;

    final searchableText = [
      music.title,
      music.artist,
      music.album,
      music.genre,
      music.lyricist,
    ].map((value) => _normalizeSearch(value.toString())).join(' ');

    return searchableText.contains(query);
  }

  List<MusicModel> get _searchResults {
    final results = _searchScope.where(_matchesMusic).toList();

    return MusicSorter.sort(
      songs: results,
      type: _sortType,
      cachedItems: cache.cachedItems,
    );
  }

  List<MusicModel> get _visibleSongs {
    return _hasSearchQuery ? _searchResults : _displaySongs;
  }

  void _openFolder(String path) {
    setState(() {
      _currentPath = path;
      _clearSearch();
    });
  }

  void _goToParent() {
    if (_currentPath.isEmpty) return;

    final parts = _currentPath.split('/');
    parts.removeLast();

    setState(() {
      _currentPath = parts.join('/');
      _clearSearch();
    });
  }

  void _openAllSongs() {
    Get.to(
      () => _MusicCollectionPage(
        title: 'همه موسیقی‌های گوشی',
        songs: widget.songs,
        player: widget.player,
        sortKey: 'device',
      ),
    );
  }

  String get _pageTitle {
    if (_currentPath.isEmpty) {
      return 'موسیقی‌های گوشی';
    }

    return _currentPath.split('/').last;
  }

  String get _pageSubtitle {
    if (_currentPath.isEmpty) {
      return '${widget.songs.length} آهنگ شناسایی‌شده در گوشی';
    }

    return '${_folderSongCount(_currentPath)} آهنگ در این پوشه و زیرپوشه‌ها';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final folders = _hasSearchQuery ? <String>[] : _childFolders;

    final songs = _visibleSongs;

    return PopScope(
      canPop: _currentPath.isEmpty,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentPath.isNotEmpty) {
          _goToParent();
        }
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: MiniPlayer(),
            ),
          ),
          body: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // هدر صفحه
              SliverAppBar(
                pinned: true,
                expandedHeight: 190,
                automaticallyImplyLeading: _currentPath.isEmpty,
                leading: _currentPath.isEmpty
                    ? null
                    : IconButton(
                        onPressed: _goToParent,
                        tooltip: 'بازگشت به پوشه قبلی',
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                title: const Text(
                  'کتابخانه دستگاه',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
                foregroundColor: Colors.white,
                backgroundColor: scheme.primary,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                actions: [
                  PopupMenuButton<MusicSortType>(
                    tooltip: 'مرتب‌سازی آهنگ‌ها',
                    initialValue: _sortType,
                    onSelected: _changeSort,
                    icon: const Icon(Icons.sort_rounded),
                    itemBuilder: (context) {
                      return MusicSortType.values.map((type) {
                        return PopupMenuItem(
                          value: type,
                          child: Row(
                            children: [
                              Expanded(child: Text(type.title)),
                              if (_sortType == type)
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: scheme.primary,
                                ),
                            ],
                          ),
                        );
                      }).toList();
                    },
                  ),
                  const SizedBox(width: 8),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      // پس‌زمینه هدر
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [
                                scheme.primary,
                                Color.lerp(
                                  scheme.primary,
                                  scheme.tertiary,
                                  0.65,
                                )!,
                              ],
                            ),
                          ),
                        ),
                      ),

                      // جزئیات تزئینی
                      Positioned(
                        top: -65,
                        left: -35,
                        child: Container(
                          width: 185,
                          height: 185,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .07),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -100,
                        right: 80,
                        child: Container(
                          width: 190,
                          height: 190,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .055),
                          ),
                        ),
                      ),

                      // اطلاعات صفحه
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 70, 22, 20),
                          child: Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: .18),
                                  ),
                                ),
                                child: Icon(
                                  _currentPath.isEmpty
                                      ? Icons.library_music_rounded
                                      : Icons.folder_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _pageTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      _pageSubtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white.withValues(
                                          alpha: .82,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // جستجو
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: .55,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: .35),
                      ),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: _currentPath.isEmpty
                            ? 'جستجو بین آهنگ‌ها، خواننده‌ها و آلبوم‌ها'
                            : 'جستجو در این پوشه و زیرپوشه‌ها',
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'پاک کردن جستجو',
                                onPressed: () {
                                  setState(() {
                                    _clearSearch();
                                  });
                                },
                                icon: const Icon(Icons.close_rounded, size: 20),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: scheme.primary.withValues(alpha: .6),
                            width: 1.2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // کارت ورود به فهرست یکپارچه
              if (!_hasSearchQuery)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Material(
                      color: scheme.primaryContainer.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _openAllSongs,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.library_music_rounded,
                                color: scheme.primary,
                                size: 30,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'همه آهنگ‌ها',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${widget.songs.length} آهنگ از حافظه گوشی',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_left_rounded),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // پوشه‌ها
              if (folders.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'پوشه‌ها (${folders.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.builder(
                    itemCount: folders.length,
                    itemBuilder: (context, index) {
                      final path = folders[index];
                      final name = path.split('/').last;
                      final count = _folderSongCount(path);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: .5,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _openFolder(path),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFD6A34C,
                                      ).withValues(alpha: .15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.folder_rounded,
                                      color: Color(0xFFD6A34C),
                                      size: 27,
                                    ),
                                  ),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$count آهنگ',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_left_rounded,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              // آهنگ‌ها یا نتایج جستجو
              if (songs.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _hasSearchQuery
                                ? 'نتایج جستجو'
                                : _currentPath.isEmpty
                                ? 'آهنگ‌های بدون پوشه'
                                : 'آهنگ‌های این پوشه',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${songs.length} آهنگ',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (!_hasSearchQuery) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'پخش تصادفی',
                            onPressed: () {
                              widget.player.playMusic(
                                songs.first,
                                sourceQueue: songs,
                              );
                              widget.player.toggleShuffle();
                            },
                            icon: const Icon(Icons.shuffle_rounded),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () {
                              widget.player.playMusic(
                                songs.first,
                                sourceQueue: songs,
                              );
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('پخش'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 35),
                  sliver: SliverList.builder(
                    itemCount: songs.length,
                    itemBuilder: (context, index) {
                      final music = songs[index];

                      return Material(
                        color: Colors.transparent,
                        child: _SongRow(
                          music: music,
                          queue: songs,
                          player: widget.player,
                        ),
                      );
                    },
                  ),
                ),
              ],

              // حالت بدون نتیجه یا پوشه خالی
              if (songs.isEmpty &&
                  (_hasSearchQuery || (folders.isEmpty && !_hasSearchQuery)))
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _hasSearchQuery
                                ? Icons.search_off_rounded
                                : Icons.folder_open_rounded,
                            size: 48,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: .55,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _hasSearchQuery
                                ? 'نتیجه‌ای برای جستجوی شما پیدا نشد'
                                : 'این پوشه خالی است',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (_hasSearchQuery) ...[
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () {
                                setState(_clearSearch);
                              },
                              child: const Text('پاک کردن جستجو'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 30)),
            ],
          ),
        ),
      ),
    );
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
      debugPrint('خطا در ذخیره‌سازی مرتب‌سازی: $e');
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
        'خطا',
        'حذف آهنگ ممکن نشد',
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
      debugPrint('خطا در جابه‌جایی: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final coverMusic = _songs.isNotEmpty ? _songs.first : null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        bottomNavigationBar: SafeArea(
          child: Padding(padding: const EdgeInsets.all(8), child: MiniPlayer()),
        ),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 225,
              backgroundColor: scheme.primary,
              foregroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,

              title: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),

              actions: [
                PopupMenuButton<MusicSortType>(
                  icon: const Icon(Icons.sort_rounded),
                  tooltip: 'مرتب‌سازی',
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
                              Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: scheme.primary,
                              ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                ),
                const SizedBox(width: 8),
              ],

              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    // پس‌زمینه
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            Color.lerp(scheme.primary, Colors.black, .12)!,
                            Color.lerp(scheme.tertiary, Colors.black, .32)!,
                            Color.lerp(scheme.primary, Colors.black, .55)!,
                          ],
                        ),
                      ),
                    ),

                    // دایره‌های تزئینی
                    Positioned(
                      top: -100,
                      left: -60,
                      child: Container(
                        width: 230,
                        height: 230,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: .055),
                        ),
                      ),
                    ),

                    Positioned(
                      right: -100,
                      bottom: -135,
                      child: Container(
                        width: 280,
                        height: 280,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .09),
                            width: 35,
                          ),
                        ),
                      ),
                    ),

                    // کاور آهنگ
                    if (coverMusic != null)
                      Positioned(
                        left: 22,
                        bottom: 30,
                        child: Transform.rotate(
                          angle: -.07,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: .3),
                                  blurRadius: 22,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Artwork(
                              music: coverMusic,
                              size: 125,
                              radius: 20,
                            ),
                          ),
                        ),
                      )
                    else
                      Positioned(
                        left: 30,
                        bottom: 42,
                        child: Icon(
                          widget.offlineMode
                              ? Icons.offline_pin_rounded
                              : Icons.library_music_rounded,
                          size: 100,
                          color: Colors.white.withValues(alpha: .16),
                        ),
                      ),

                    // اطلاعات مجموعه
                    Positioned(
                      right: 24,
                      left: coverMusic != null ? 160 : 24,
                      bottom: 42,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Text(
                              widget.offlineMode
                                  ? 'کتابخانه آفلاین'
                                  : 'مجموعه موسیقی',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .9),
                                fontSize: 11,
                              ),
                            ),
                          ),

                          const SizedBox(height: 13),

                          Text(
                            '${_songs.length} آهنگ',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            widget.offlineMode
                                ? 'آهنگ‌های ذخیره‌شده شما'
                                : 'موسیقی‌های انتخاب‌شده برای شما',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .75),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_displaySongs.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_displaySongs.length} آهنگ',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                      IconButton(
                        tooltip: 'پخش تصادفی',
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
                        label: const Text('پخش'),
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
                        ? 'هنوز آهنگی ذخیره نشده'
                        : 'هنوز چیزی اینجا نیست',
                  ),
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                sliver:
                    widget.onReorder != null &&
                        _sortType == MusicSortType.manual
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        bottomNavigationBar: SafeArea(
          child: Padding(padding: EdgeInsets.all(8), child: MiniPlayer()),
        ),
        appBar: AppBar(title: const Text('هنرمندان')),
        body: Obx(() {
          final artists = library.artists;

          if (artists.isEmpty) {
            return const Center(child: Text('هنرمندی پیدا نشد'));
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
                subtitle: Text('${artist.songCount} آهنگ'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Get.to(
                    () => _ArtistDetailPage(artist: artist, player: player),
                  );
                },
              );
            },
          );
        }),
      ),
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

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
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
                          '${artist.songCount} آهنگ',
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
                        label: const Text('پخش'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  const _SectionHeader(title: 'همه آهنگ‌ها'),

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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        bottomNavigationBar: SafeArea(
          child: Padding(padding: EdgeInsets.all(8), child: MiniPlayer()),
        ),
        appBar: AppBar(title: const Text('آلبوم‌ها')),
        body: Obx(() {
          final albums = library.albums;

          if (albums.isEmpty) {
            return const Center(child: Text('آلبومی پیدا نشد'));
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
                          Artwork(
                            music: album.coverMusic,
                            size: 300,
                            radius: 14,
                          ),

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
                      '${album.songCount} آهنگ',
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
      ),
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        bottomNavigationBar: SafeArea(
          child: Padding(padding: EdgeInsets.all(8), child: MiniPlayer()),
        ),
        appBar: AppBar(
          title: const Text('فهرست‌های پخش'),
          actions: [
            IconButton(
              tooltip: 'ساخت فهرست پخش',
              onPressed: onCreatePlaylist,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: onCreatePlaylist,
          icon: const Icon(Icons.add_rounded),
          label: const Text('فهرست تازه'),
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
                      'هنوز فهرست پخشی نساخته‌ای',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'یک فهرست بساز و آهنگ‌های محبوبت را به آن اضافه کن.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 22),

                    FilledButton.icon(
                      onPressed: onCreatePlaylist,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('ساخت فهرست پخش'),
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

                subtitle: Text('${songs.length} آهنگ'),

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
                    PopupMenuItem(value: 'rename', child: Text('تغییر نام')),
                    PopupMenuItem(value: 'delete', child: Text('حذف')),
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
      ),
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
                  title: const Text('پخش همین آهنگ'),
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
                        ? 'حذف از آهنگ‌های پسندیده'
                        : 'افزودن به آهنگ‌های پسندیده',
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
                  title: const Text('افزودن به فهرست پخش'),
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
                      'حذف از این فهرست',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () async {
                      Navigator.pop(sheetContext);

                      final confirmed = await Get.dialog<bool>(
                        AlertDialog(
                          title: const Text('آهنگ حذف شود؟'),
                          content: Text(
                            '${music.title} از این فهرست پخش حذف شود؟',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text('لغو'),
                            ),
                            FilledButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text('حذف کردن'),
                            ),
                          ],
                        ),
                      );

                      if (confirmed != true) return;

                      try {
                        await onRemove!(music);

                        Get.snackbar(
                          'حذف شد',
                          '${music.title} از فهرست حذف شد',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      } catch (_) {
                        Get.snackbar(
                          'خطا',
                          'حذف آهنگ ممکن نشد',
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
                          ? 'در حال دریافت...'
                          : isCached
                          ? 'حذف نسخه آفلاین'
                          : 'ذخیره برای پخش آفلاین',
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
                //     title: const Text('آلبوم'),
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
                    title: const Text('سبک موسیقی'),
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
                    title: const Text('ترانه‌سرا'),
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
                        'افزودن به فهرست پخش',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'ساخت فهرست پخش',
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
                          'هنوز فهرست پخشی نساخته‌ای',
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
                          label: const Text('ساخت فهرست پخش'),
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
                          subtitle: Text('${playlist.musicIds.length} آهنگ'),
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
                                      'به فهرست اضافه شد',
                                      '${music.title} به ${playlist.name} اضافه شد',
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
        title: const Text('ساخت فهرست پخش'),
        content: TextField(
          controller: textController,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'نام فهرست پخش'),
          onSubmitted: (value) {
            Get.back(result: value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
            },
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () {
              Get.back(result: textController.text);
            },
            child: const Text('ساختن'),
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
        'فهرست ساخته شد',
        '${music.title} به ${playlist.name} اضافه شد',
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

      return Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).colorScheme.surfaceContainerLow.withValues(alpha: .72),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.outlineVariant.withValues(alpha: .22),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            player.playMusic(music, sourceQueue: queue);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                  tooltip: 'گزینه‌های بیشتر',
                  onPressed: () {
                    _showOptions(context);
                  },
                  icon: const Icon(Icons.more_vert_rounded),
                ),
              ],
            ),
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
    final scheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: subtitle == null ? 23 : 34,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.35,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              foregroundColor: scheme.primary,
            ),
            child: Text(
              actionText!,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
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
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.tertiary,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .22),
                  blurRadius: 22,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: Icon(icon, size: 36, color: Colors.white),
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
            label: const Text('تلاش دوباره'),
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
                    '${songs.length} آهنگ',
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
                    '${artist.songCount} آهنگ',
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
