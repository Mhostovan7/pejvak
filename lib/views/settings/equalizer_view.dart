import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/player_controller.dart';

class EqualizerView extends GetView<PlayerController> {
  const EqualizerView({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) {
      return Scaffold(
        appBar: AppBar(title: const Text('اکولایزر')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Text(
              'اکولایزر داخلی just_audio فعلاً فقط روی Android در دسترس است.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('اکولایزر'),
        actions: [
          Obx(
            () => Switch(
              value: controller.equalizerEnabled.value,
              onChanged: controller.setEqualizerEnabled,
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Obx(
        () => RefreshIndicator(
          onRefresh: controller.refreshEqualizer,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.surround_sound_rounded),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'تقویت صدا',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            '${controller.loudnessDb.value.toStringAsFixed(1)} dB',
                          ),
                        ],
                      ),
                      Slider(
                        min: 0,
                        max: 12,
                        divisions: 24,
                        value: controller.loudnessDb.value.clamp(0, 12),
                        onChanged: controller.setLoudness,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: controller.equalizerBands.isEmpty
                      ? Column(
                          children: [
                            const SizedBox(height: 14),
                            const Icon(Icons.equalizer_rounded, size: 46),
                            const SizedBox(height: 12),
                            const Text(
                              'اکولایزر را روشن کن و یک آهنگ پخش کن تا باندهای دستگاه خوانده شوند.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 15),
                            FilledButton(
                              onPressed: controller.refreshEqualizer,
                              child: const Text('بارگذاری باندها'),
                            ),
                            const SizedBox(height: 10),
                          ],
                        )
                      : SizedBox(
                          height: 370,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: controller.equalizerBands.map((band) {
                              final minDb = controller.equalizerMinDb.value;
                              final maxDb = controller.equalizerMaxDb.value;

                              final gain =
                                  band.gain.clamp(minDb, maxDb).toDouble();

                              return Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      gain.toStringAsFixed(1),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                    const SizedBox(height: 8),
                                    Expanded(
                                      child: RotatedBox(
                                        quarterTurns: 3,
                                        child: Slider(
                                          min: minDb,
                                          max: maxDb,
                                          value: gain,
                                          onChanged: controller
                                                  .equalizerEnabled.value
                                              ? (value) {
                                                  controller.setBandGain(
                                                    band,
                                                    value,
                                                  );
                                                }
                                              : null,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _freq(band.centerFrequency),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _freq(double hz) {
    if (hz >= 1000) {
      return '${(hz / 1000).toStringAsFixed(hz >= 10000 ? 0 : 1)}k';
    }
    return hz.toStringAsFixed(0);
  }
}
