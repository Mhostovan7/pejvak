import 'package:get/get.dart';

import '../../controllers/library_controller.dart';
import '../../controllers/player_controller.dart';
import '../../controllers/settings_controller.dart';

import '../../services/cache_service.dart';
import '../../services/local_music_service.dart';
import '../../services/online_music_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(SettingsController(), permanent: true);

    Get.put(LocalMusicService(), permanent: true);

    Get.put(OnlineMusicService(), permanent: true);

    final cacheService = Get.put(CacheService(), permanent: true);

    cacheService.init();

    Get.put(PlayerController(), permanent: true);

    Get.put(LibraryController(), permanent: true);
  }
}
