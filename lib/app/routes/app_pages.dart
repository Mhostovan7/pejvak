import 'package:get/get.dart';

import '../../views/home/home_view.dart';
import '../../views/player/player_view.dart';
import '../../views/settings/equalizer_view.dart';
import '../../views/settings/settings_view.dart';

abstract class Routes {
  static const home = '/';
  static const player = '/player';
  static const settings = '/settings';
  static const equalizer = '/equalizer';
}

class AppPages {
  static const initial = Routes.home;

  static final routes = <GetPage<dynamic>>[
    GetPage(name: Routes.home, page: () => const HomeView()),
    GetPage(name: Routes.player, page: () => const PlayerView()),
    GetPage(name: Routes.settings, page: () => const SettingsView()),
    GetPage(name: Routes.equalizer, page: () => const EqualizerView()),
  ];
}
