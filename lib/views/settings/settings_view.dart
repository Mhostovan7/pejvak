import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../controllers/player_controller.dart';
import '../../controllers/settings_controller.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final player = Get.find<PlayerController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('تنظیمات'),
      ),
      body: Obx(
        () => ListView(
          padding: const EdgeInsets.fromLTRB(
            16,
            10,
            16,
            32,
          ),
          children: [
            _section(
              context,
              title: 'ظاهر',
              children: [
                // SegmentedButton<ThemeMode>(
                //   segments: const [
                //     ButtonSegment(
                //       value: ThemeMode.system,
                //       icon: Icon(
                //         Icons.brightness_auto_rounded,
                //       ),
                //       label: Text('سیستم'),
                //     ),
                //     ButtonSegment(
                //       value: ThemeMode.light,
                //       icon: Icon(
                //         Icons.light_mode_rounded,
                //       ),
                //       label: Text('روشن'),
                //     ),
                //     ButtonSegment(
                //       value: ThemeMode.dark,
                //       icon: Icon(
                //         Icons.dark_mode_rounded,
                //       ),
                //       label: Text('تیره'),
                //     ),
                //   ],
                //   selected: {
                //     controller.themeMode.value,
                //   },
                //   onSelectionChanged: (value) {
                //     controller.setThemeMode(
                //       value.first,
                //     );
                //   },
                // ),

                // const SizedBox(height: 18),

                Text(
                  'رنگ اصلی',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium,
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: controller
                      .accentChoices
                      .map(
                    (color) {
                      final selected =
                          controller
                                  .accentSeed
                                  .value ==
                              color;

                      return InkWell(
                        borderRadius:
                            BorderRadius.circular(
                          99,
                        ),
                        onTap: () {
                          controller.setAccent(
                            color,
                          );
                        },
                        child:
                            AnimatedContainer(
                          duration: const Duration(
                            milliseconds: 220,
                          ),
                          width:
                              selected ? 45 : 39,
                          height:
                              selected ? 45 : 39,
                          decoration:
                              BoxDecoration(
                            color: Color(color),
                            shape:
                                BoxShape.circle,
                            border: selected
                                ? Border.all(
                                    color: Theme.of(
                                      context,
                                    )
                                        .colorScheme
                                        .onSurface,
                                    width: 3,
                                  )
                                : null,
                          ),
                          child: selected
                              ? const Icon(
                                  Icons
                                      .check_rounded,
                                  color:
                                      Colors.white,
                                )
                              : null,
                        ),
                      );
                    },
                  ).toList(),
                ),
              ],
            ),

            const SizedBox(height: 14),

            _section(
              context,
              title: 'پخش',
              children: [
                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: const Icon(
                    Icons.equalizer_rounded,
                  ),
                  title: const Text(
                    'اکولایزر',
                  ),
                  subtitle: const Text(
                    'تنظیم باندهای فرکانسی و تقویت صدا',
                  ),
                  trailing: const Icon(
                    Icons
                        .chevron_right_rounded,
                  ),
                  onTap: () {
                    Get.toNamed(
                      Routes.equalizer,
                    );
                  },
                ),

                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: const Icon(
                    Icons.speed_rounded,
                  ),
                  title: const Text(
                    'سرعت پخش',
                  ),
                  subtitle: Text(
                    '${player.speed.value.toStringAsFixed(2)}x',
                  ),
                  trailing: SizedBox(
                    width: 150,
                    child: Slider(
                      min: .5,
                      max: 2,
                      divisions: 6,
                      value: player
                          .speed.value
                          .clamp(
                            .5,
                            2,
                          ),
                      onChanged:
                          player.setSpeed,
                    ),
                  ),
                ),

                SwitchListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  secondary: const Icon(
                    Icons
                        .download_for_offline_outlined,
                  ),
                  title: const Text(
                    'ذخیره خودکار آفلاین',
                  ),
                  subtitle: const Text(
                    'آهنگ‌های آنلاین هنگام پخش به‌صورت خودکار ذخیره شوند',
                  ),
                  value: controller
                      .autoSaveOffline.value,
                  onChanged: controller
                      .setAutoSaveOffline,
                ),
              ],
            ),

            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }

  Widget _section(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          18,
          18,
          18,
          14,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge,
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}
