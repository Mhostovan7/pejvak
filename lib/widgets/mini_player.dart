import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/routes/app_pages.dart';
import '../controllers/player_controller.dart';
import 'artwork.dart';

class MiniPlayer extends GetView<PlayerController> {
  const MiniPlayer({super.key});
  @override
  Widget build(BuildContext context) => Obx(() {
    final music = controller.current.value;
    if (music == null) return const SizedBox.shrink();
    final progress = controller.duration.value.inMilliseconds <= 0
        ? 0.0
        : (controller.position.value.inMilliseconds /
                  controller.duration.value.inMilliseconds)
              .clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: .92),
            child: InkWell(
              onTap: () => Get.toNamed(Routes.player),
              child: SizedBox(
                height: 68,
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: Row(
                          children: [
                            Hero(
                              tag: 'art_${music.id}',
                              child: Artwork(music: music, size: 50, radius: 9),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    music.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14.5),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    music.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                             IconButton(
                              onPressed: controller.next,
                              icon: const Icon(Icons.skip_next_rounded),
                              iconSize: 28,
                            ),
                            IconButton(
                              onPressed: controller.togglePlay,
                              icon: Icon(
                                controller.isPlaying.value
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              iconSize: 30,
                            ),
                           
                          ],
                        ),
                      ),
                    ),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 2,
                      backgroundColor: Colors.transparent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  });
}
