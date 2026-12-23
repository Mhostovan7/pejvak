import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class SettingsController extends GetxController {
  final GetStorage _box = GetStorage();

  final themeMode = ThemeMode.system.obs;
  final accentSeed = 0xFF7C4DFF.obs;

  final rememberQueue = true.obs;
  final autoPlayOnline = false.obs;

  final autoSaveOffline = false.obs;

  final List<int> accentChoices = const [
    0xFF7C4DFF,
    0xFF00B8D4,
    0xFFFF4081,
    0xFFFF6D00,
    0xFF00C853,
    0xFF2979FF,
  ];

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  void _load() {
    final mode =
        _box.read<String>('theme_mode') ??
        'system';

    themeMode.value = switch (mode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    accentSeed.value =
        _box.read<int>('accent_seed') ??
        0xFF7C4DFF;

    rememberQueue.value =
        _box.read<bool>('remember_queue') ??
        true;

    autoPlayOnline.value =
        _box.read<bool>('autoplay_online') ??
        false;

    autoSaveOffline.value =
        _box.read<bool>('auto_save_offline') ??
        false;
  }

  Future<void> setThemeMode(
    ThemeMode mode,
  ) async {
    themeMode.value = mode;

    try {
      await _box.write(
        'theme_mode',
        switch (mode) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          _ => 'system',
        },
      );
    } catch (_) {}
  }

  Future<void> setAccent(
    int value,
  ) async {
    accentSeed.value = value;

    try {
      await _box.write(
        'accent_seed',
        value,
      );
    } catch (_) {}
  }

  Future<void> setRememberQueue(
    bool value,
  ) async {
    rememberQueue.value = value;

    try {
      await _box.write(
        'remember_queue',
        value,
      );
    } catch (_) {}
  }

  Future<void> setAutoPlayOnline(
    bool value,
  ) async {
    autoPlayOnline.value = value;

    try {
      await _box.write(
        'autoplay_online',
        value,
      );
    } catch (_) {}
  }

  Future<void> setAutoSaveOffline(
    bool value,
  ) async {
    autoSaveOffline.value = value;

    try {
      await _box.write(
        'auto_save_offline',
        value,
      );
    } catch (_) {}
  }
}