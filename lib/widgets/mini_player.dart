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

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final totalMs = controller.duration.value.inMilliseconds;
    final currentMs = controller.position.value.inMilliseconds;

    final progress = totalMs <= 0 ? 0.0 : (currentMs / totalMs).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(9, 0, 9, 7),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Material(
            color: const Color(0xE91A1B21),
            child: InkWell(
              onTap: () => Get.toNamed(Routes.player),
              child: Container(
                height: 78,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(21),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .09),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Hero(
                              tag: 'art_${music.id}',
                              child: Artwork(
                                music: music,
                                size: 54,
                                radius: 13,
                              ),
                            ),

                            const SizedBox(width: 11),

                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    music.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    music.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.white.withValues(
                                        alpha: .58,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 5),

                            _MiniPlayerButton(
                              icon: Icons.skip_next_rounded,
                              onTap: controller.next,
                              size: 39,
                            ),
                            const SizedBox(width: 3),

                            _MiniPlayerButton(
                              icon: controller.isPlaying.value
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              onTap: controller.togglePlay,
                              size: 43,
                              filled: true,
                              color: scheme.primary,
                            ),

                            const SizedBox(width: 3),
                            _MiniPlayerButton(
                              icon: Icons.skip_previous_rounded,
                              onTap: controller.previous,
                              size: 39,
                            ),
                          ],
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          height: 2.5,
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: Colors.white.withValues(
                              alpha: .08,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              scheme.primary,
                            ),
                          ),
                        ),
                      ),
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

class _MiniPlayerButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool filled;
  final Color? color;

  const _MiniPlayerButton({
    required this.icon,
    required this.onTap,
    required this.size,
    this.filled = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled
          ? (color ?? Theme.of(context).colorScheme.primary)
          : Colors.white.withValues(alpha: .055),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: filled ? 26 : 23,
            color: filled ? Colors.white : Colors.white.withValues(alpha: .85),
          ),
        ),
      ),
    );
  }
}
