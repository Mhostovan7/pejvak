import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../controllers/library_controller.dart';
import '../../controllers/player_controller.dart';
import '../../services/cache_service.dart';
import '../../widgets/artwork.dart';

class PlayerView extends GetView<PlayerController> {
  const PlayerView({super.key});

  LibraryController get library =>
      Get.find<LibraryController>();

  CacheService get cache =>
      Get.find<CacheService>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final music = controller.current.value;

      if (music == null) {
        return const Scaffold(
          body: Center(
            child: Text(
              'Nothing is playing',
            ),
          ),
        );
      }

      final isFavorite =
          library.isFavorite(music.id);

      final isCached =
          cache.isCached(music.id);

      final isDownloading =
          cache.isDownloading(music.id);

      final progress =
          cache.progressOf(music.id);

      return Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            _background(
              context,
              music,
            ),

            BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 48,
                sigmaY: 48,
              ),
              child: Container(
                color: Colors.black.withValues(
                  alpha: .62,
                ),
              ),
            ),

            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(
                      alpha: .05,
                    ),
                    Colors.black.withValues(
                      alpha: .28,
                    ),
                    Colors.black.withValues(
                      alpha: .78,
                    ),
                  ],
                ),
              ),
            ),

            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  18,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: Get.back,
                          icon: const Icon(
                            Icons
                                .keyboard_arrow_down_rounded,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),

                        const Spacer(),

                        Column(
                          children: [
                            const Text(
                              'NOW PLAYING',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                letterSpacing: 1.3,
                              ),
                            ),
                            // Text(
                            //   music.album ?? 'Music',
                            //   maxLines: 1,
                            //   overflow:
                            //       TextOverflow.ellipsis,
                            //   style: const TextStyle(
                            //     color: Colors.white,
                            //     fontSize: 12,
                            //   ),
                            // ),
                          ],
                        ),

                        const Spacer(),

                        IconButton(
                          onPressed: () {
                            _showMoreOptions(
                              context,
                              music,
                            );
                          },
                          icon: const Icon(
                            Icons.more_horiz_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    Hero(
                      tag: 'art_${music.id}',
                      child: Artwork(
                        music: music,
                        size: (
                          MediaQuery.sizeOf(
                                context,
                              ).width -
                              48
                        ).clamp(
                          250,
                          430,
                        ),
                        radius: 12,
                      ),
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                music.title,
                                maxLines: 1,
                                overflow:
                                    TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 23,
                                  fontWeight:
                                      FontWeight.w600,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Row(
                                children: [
                                  if (isCached) ...[
                                    const Icon(
                                      Icons.offline_pin_rounded,
                                      size: 14,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(
                                      width: 5,
                                    ),
                                  ],
                                  Expanded(
                                    child: Text(
                                      music.artist,
                                      maxLines: 1,
                                      overflow:
                                          TextOverflow
                                              .ellipsis,
                                      style:
                                          const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        IconButton(
                          tooltip: isFavorite
                              ? 'Remove from Liked Songs'
                              : 'Add to Liked Songs',
                          onPressed: () async {
                            await library.toggleFavorite(
                              music,
                            );
                          },
                          icon: Icon(
                            isFavorite
                                ? Icons.favorite_rounded
                                : Icons
                                    .favorite_border_rounded,
                            color: isFavorite
                                ? Theme.of(context)
                                    .colorScheme
                                    .primary
                                : Colors.white,
                            size: 29,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    _Seek(
                      controller: controller,
                    ),

                    const SizedBox(height: 4),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed:
                              controller.toggleShuffle,
                          icon: Icon(
                            Icons.shuffle_rounded,
                            color: controller
                                    .shuffleEnabled.value
                                ? Theme.of(context)
                                    .colorScheme
                                    .primary
                                : Colors.white70,
                          ),
                        ),

                        IconButton(
                          onPressed:
                              controller.previous,
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),

                        GestureDetector(
                          onTap:
                              controller.togglePlay,
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration:
                                const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            child: controller
                                    .isLoading.value
                                ? const Padding(
                                    padding:
                                        EdgeInsets.all(
                                      22,
                                    ),
                                    child:
                                        CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    controller
                                            .isPlaying.value
                                        ? Icons
                                            .pause_rounded
                                        : Icons
                                            .play_arrow_rounded,
                                    color: Colors.black,
                                    size: 38,
                                  ),
                          ),
                        ),

                        IconButton(
                          onPressed: controller.next,
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),

                        IconButton(
                          onPressed:
                              controller.cycleLoopMode,
                          icon: Icon(
                            controller
                                        .loopMode.value ==
                                    LoopMode.one
                                ? Icons
                                    .repeat_one_rounded
                                : Icons.repeat_rounded,
                            color: controller
                                        .loopMode.value !=
                                    LoopMode.off
                                ? Theme.of(context)
                                    .colorScheme
                                    .primary
                                : Colors.white70,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    if (isDownloading)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: 8,
                        ),
                        child: Column(
                          children: [
                            LinearProgressIndicator(
                              value: progress > 0
                                  ? progress
                                  : null,
                              backgroundColor:
                                  Colors.white12,
                            ),
                            const SizedBox(height: 5),
                            Align(
                              alignment:
                                  Alignment.centerRight,
                              child: Text(
                                progress > 0
                                    ? 'Saving offline ${(progress * 100).toStringAsFixed(0)}%'
                                    : 'Saving offline...',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    Row(
                      children: [
                        IconButton(
                          tooltip: isCached
                              ? 'Available offline'
                              : 'Make available offline',
                          onPressed: isDownloading
                              ? null
                              : () async {
                                  if (isCached) {
                                    await controller
                                        .removeOfflineDownload(
                                      music,
                                    );
                                  } else {
                                    await controller
                                        .downloadForOffline(
                                      music,
                                    );
                                  }
                                },
                          icon: Icon(
                            isCached
                                ? Icons
                                    .offline_pin_rounded
                                : Icons
                                    .download_for_offline_outlined,
                            color: isCached
                                ? Theme.of(context)
                                    .colorScheme
                                    .primary
                                : Colors.white70,
                          ),
                        ),

                        IconButton(
                          tooltip: 'Add to playlist',
                          onPressed: () {
                            _showPlaylistPicker(
                              context,
                              music,
                            );
                          },
                          icon: const Icon(
                            Icons
                                .playlist_add_rounded,
                            color: Colors.white70,
                          ),
                        ),

                        const Spacer(),

                        IconButton(
                          onPressed: _showQueue,
                          icon: const Icon(
                            Icons.queue_music_rounded,
                            color: Colors.white70,
                          ),
                        ),

                        IconButton(
                          onPressed: () {
                            _showMusicInfo(
                              context,
                              music,
                            );
                          },
                          icon: const Icon(
                            Icons.info_outline_rounded,
                            color: Colors.white70,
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
      );
    });
  }

  Widget _background(
    BuildContext context,
    dynamic music,
  ) {
    if (music.coverUrl?.isNotEmpty == true) {
      return Image.network(
        music.coverUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return _gradient(context);
        },
      );
    }

    if (music.artworkBytes != null &&
        music.artworkBytes!.isNotEmpty) {
      return Image.memory(
        music.artworkBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return _gradient(context);
        },
      );
    }

    return _gradient(context);
  }

  Widget _gradient(
    BuildContext context,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context)
                .colorScheme
                .primary,
            Theme.of(context)
                .colorScheme
                .tertiary,
            const Color(0xFF111216),
          ],
        ),
      ),
    );
  }

  Future<void> _showMoreOptions(
    BuildContext context,
    dynamic music,
  ) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return Obx(() {
          final isFavorite =
              library.isFavorite(
            music.id,
          );

          final isCached =
              cache.isCached(
            music.id,
          );

          final isDownloading =
              cache.isDownloading(
            music.id,
          );

          return Padding(
            padding: const EdgeInsets.fromLTRB(
              18,
              4,
              18,
              26,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Artwork(
                      music: music,
                      size: 62,
                      radius: 9,
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            music.title,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style:
                                const TextStyle(
                              fontSize: 16,
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            music.artist,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                const Divider(),

                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons
                            .favorite_border_rounded,
                  ),
                  title: Text(
                    isFavorite
                        ? 'Remove from Liked Songs'
                        : 'Add to Liked Songs',
                  ),
                  onTap: () async {
                    await library.toggleFavorite(
                      music,
                    );
                  },
                ),

                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: const Icon(
                    Icons.playlist_add_rounded,
                  ),
                  title: const Text(
                    'Add to playlist',
                  ),
                  onTap: () {
                    Navigator.pop(
                      sheetContext,
                    );

                    _showPlaylistPicker(
                      context,
                      music,
                    );
                  },
                ),

                if (music.isOnline)
                  ListTile(
                    contentPadding:
                        EdgeInsets.zero,
                    leading: Icon(
                      isCached
                          ? Icons
                              .offline_pin_rounded
                          : Icons
                              .download_for_offline_outlined,
                    ),
                    title: Text(
                      isDownloading
                          ? 'Downloading...'
                          : isCached
                              ? 'Remove offline download'
                              : 'Make available offline',
                    ),
                    onTap: isDownloading
                        ? null
                        : () async {
                            if (isCached) {
                              await controller
                                  .removeOfflineDownload(
                                music,
                              );
                            } else {
                              await controller
                                  .downloadForOffline(
                                music,
                              );
                            }
                          },
                  ),

                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: const Icon(
                    Icons.info_outline_rounded,
                  ),
                  title: const Text(
                    'Music info',
                  ),
                  onTap: () {
                    Navigator.pop(
                      sheetContext,
                    );

                    _showMusicInfo(
                      context,
                      music,
                    );
                  },
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Future<void> _showPlaylistPicker(
    BuildContext context,
    dynamic music,
  ) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return Obx(() {
          final playlists =
              library.playlists;

          return Padding(
            padding: const EdgeInsets.fromLTRB(
              18,
              4,
              18,
              26,
            ),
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
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.pop(
                          sheetContext,
                        );

                        _createPlaylistAndAdd(
                          context,
                          music,
                        );
                      },
                      icon: const Icon(
                        Icons.add_rounded,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                if (playlists.isEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(
                      vertical: 26,
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.queue_music_rounded,
                          size: 52,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No playlists yet',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight:
                                FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 15),
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(
                              sheetContext,
                            );

                            _createPlaylistAndAdd(
                              context,
                              music,
                            );
                          },
                          icon: const Icon(
                            Icons.add_rounded,
                          ),
                          label: const Text(
                            'Create playlist',
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount:
                          playlists.length,
                      itemBuilder:
                          (context, index) {
                        final playlist =
                            playlists[index];

                        final contains =
                            playlist.musicIds
                                .contains(
                          music.id,
                        );

                        return ListTile(
                          contentPadding:
                              EdgeInsets.zero,
                          title: Text(
                            playlist.name,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                          ),
                          subtitle: Text(
                            '${playlist.musicIds.length} songs',
                          ),
                          trailing: contains
                              ? Icon(
                                  Icons
                                      .check_circle_rounded,
                                  color:
                                      Theme.of(
                                    context,
                                  )
                                          .colorScheme
                                          .primary,
                                )
                              : null,
                          onTap: contains
                              ? null
                              : () async {
                                  await library
                                      .addToPlaylist(
                                    playlist.id,
                                    music,
                                  );

                                  if (sheetContext
                                      .mounted) {
                                    Navigator.pop(
                                      sheetContext,
                                    );
                                  }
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

  Future<void> _createPlaylistAndAdd(
    BuildContext context,
    dynamic music,
  ) async {
    final textController =
        TextEditingController();

    final name =
        await Get.dialog<String>(
      AlertDialog(
        title: const Text(
          'Create playlist',
        ),
        content: TextField(
          controller:
              textController,
          autofocus: true,
          decoration:
              const InputDecoration(
            hintText: 'Playlist name',
          ),
          onSubmitted: (value) {
            Get.back(
              result: value,
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
            },
            child: const Text(
              'Cancel',
            ),
          ),
          FilledButton(
            onPressed: () {
              Get.back(
                result:
                    textController.text,
              );
            },
            child: const Text(
              'Create',
            ),
          ),
        ],
      ),
    );

    if (name == null ||
        name.trim().isEmpty) {
      return;
    }

    final playlist =
        await library.createPlaylist(
      name.trim(),
    );

    if (playlist == null) {
      return;
    }

    await library.addToPlaylist(
      playlist.id,
      music,
    );
  }

  void _showMusicInfo(
    BuildContext context,
    dynamic music,
  ) {
    Get.bottomSheet(
      SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            20,
            14,
            20,
            28,
          ),
          decoration: BoxDecoration(
            color: Get.theme
                .colorScheme.surface,
            borderRadius:
                const BorderRadius.vertical(
              top: Radius.circular(26),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Get.theme
                        .colorScheme
                        .onSurface
                        .withValues(
                          alpha: .25,
                        ),
                    borderRadius:
                        BorderRadius.circular(
                      4,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Music info',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),

              const SizedBox(height: 14),

              _infoRow(
                'Title',
                music.title,
              ),

              _infoRow(
                'Artist',
                music.artist,
              ),

              // if (music.album
              //         ?.trim()
              //         .isNotEmpty ==
              //     true)
              //   _infoRow(
              //     'Album',
              //     music.album!,
              //   ),

              if (music.genre
                      ?.trim()
                      .isNotEmpty ==
                  true)
                _infoRow(
                  'Genre',
                  music.genre!,
                ),

              if (music.lyricist
                      ?.trim()
                      .isNotEmpty ==
                  true)
                _infoRow(
                  'Lyricist',
                  music.lyricist!,
                ),

              if (music.releaseYear != null)
                _infoRow(
                  'Year',
                  music.releaseYear
                      .toString(),
                ),

              _infoRow(
                'Play count',
                controller
                    .getPlayCount(
                      music.id,
                    )
                    .toString(),
              ),

              _infoRow(
                'Offline',
                cache.isCached(
                  music.id,
                )
                    ? 'Yes'
                    : 'No',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 7,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: TextStyle(
                color: Get.theme
                    .colorScheme
                    .onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
            ),
          ),
        ],
      ),
    );
  }

 
void _showQueue() {
  Get.bottomSheet(
    SafeArea(
      child: Container(
        height: Get.height * .68,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        decoration: BoxDecoration(
          color: Get.theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(26),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Get.theme.colorScheme.onSurface
                    .withValues(alpha: .25),
                borderRadius: BorderRadius.circular(4),
              ),
            ),

            const SizedBox(height: 16),

            Text(
              'Next in queue',
              style: Get.textTheme.titleLarge,
            ),

            const SizedBox(height: 10),

            Expanded(
              child: Obx(
                () => ReorderableListView.builder(
                  itemCount: controller.queue.length,
                  buildDefaultDragHandles: false,
                  onReorder: (oldIndex, newIndex) {
                    if (newIndex > oldIndex) {
                      newIndex--;
                    }

                    controller.reorderQueue(
                      oldIndex,
                      newIndex,
                    );
                  },
                  itemBuilder: (_, i) {
                    final m = controller.queue[i];

                    final selected =
                        i == controller.currentIndex.value;

                    return ReorderableDelayedDragStartListener(
                      key: ValueKey(m.id),
                      index: i,
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          selected: selected,
                          leading: Artwork(
                            music: m,
                            size: 46,
                            radius: 5,
                          ),
                          title: Text(
                            m.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            m.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (selected)
                                const Icon(
                                  Icons.graphic_eq_rounded,
                                ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.drag_handle_rounded,
                              ),
                            ],
                          ),
                          onTap: () async {
                            try {
                              await controller.player.seek(
                                Duration.zero,
                                index: i,
                              );

                              await controller.player.play();
                            } catch (_) {}
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

}

class _Seek extends StatelessWidget {
  final PlayerController controller;

  const _Seek({
    required this.controller,
  });

  String fmt(
    Duration d,
  ) {
    final m = d.inMinutes;

    final s =
        d.inSeconds % 60;

    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return Obx(() {
      final duration =
          controller.duration.value;

      final position =
          controller.position.value;

      final total =
          duration.inMilliseconds;

      final safeTotal =
          total > 0 ? total : 1;

      final pos =
          position.inMilliseconds.clamp(
        0,
        safeTotal,
      );

      return Column(
        children: [
          SliderTheme(
            data: Theme.of(context)
                .sliderTheme
                .copyWith(
                  activeTrackColor:
                      Colors.white,
                  inactiveTrackColor:
                      Colors.white24,
                  thumbColor:
                      Colors.white,
                  trackHeight: 3,
                  overlayShape:
                      SliderComponentShape
                          .noOverlay,
                ),
            child: Slider(
              min: 0,
              max:
                  safeTotal.toDouble(),
              value: pos.toDouble(),
              onChanged: total > 0
                  ? (value) {
                      controller.seek(
                        Duration(
                          milliseconds:
                              value.round(),
                        ),
                      );
                    }
                  : null,
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 5,
            ),
            child: Row(
              children: [
                Text(
                  fmt(position),
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                Text(
                  fmt(duration),
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}