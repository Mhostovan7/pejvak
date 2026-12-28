import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'app/bindings/initial_binding.dart';
import 'app/routes/app_pages.dart';
import 'app/theme/app_theme.dart';
import 'controllers/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  //! جاش عوض میشه
  try {
    await GetStorage.init();
  } catch (_) {}

  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.example.music.audio',
      androidNotificationChannelName: 'Music playback',
      androidNotificationOngoing: true,
    );
  } catch (_) {}

  InitialBinding().dependencies();

  runApp(const MusicApp());
}

class MusicApp extends GetView<SettingsController> {
  const MusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Music',
        initialRoute: AppPages.initial,
        getPages: AppPages.routes,
        theme: AppTheme.light(controller.accentSeed.value),
        darkTheme: AppTheme.dark(controller.accentSeed.value),
        themeMode: controller.themeMode.value,
        defaultTransition: Transition.cupertino,
        transitionDuration: const Duration(milliseconds: 320),
      ),
    );
  }
}
