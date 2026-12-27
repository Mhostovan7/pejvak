
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../controllers/library_controller.dart';
import '../../services/cache_service.dart';

class StartupView extends StatefulWidget {
  const StartupView({super.key});

  @override
  State<StartupView> createState() => _StartupViewState();
}

class _StartupViewState extends State<StartupView> {
  String _status = 'در حال آماده‌سازی پژواک...';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final cache = Get.find<CacheService>();
    final library = Get.find<LibraryController>();

    try {
      if (mounted) {
        setState(() => _status = 'در حال بررسی آهنگ‌های ذخیره‌شده...');
      }

      // آماده‌سازی فایل‌ها و اطلاعات آهنگ‌های دانلودشده
      await cache.init();

      if (mounted) {
        setState(() => _status = 'در حال دریافت اطلاعات موسیقی...');
      }

      // منتظر پایان بارگذاری اولیه کتابخانه می‌مانیم.
      // محدودیت زمانی برای جلوگیری از گیرکردن صفحه شروع.
      final deadline = DateTime.now().add(
        const Duration(seconds: 20),
      );

      while (
        (library.onlineLoading.value ||
            library.deviceLoading.value) &&
        DateTime.now().isBefore(deadline)
      ) {
        await Future.delayed(
          const Duration(milliseconds: 100),
        );
      }

      // اگر اینترنت در دسترس نبود، آهنگ‌های دانلودشده
      // به‌عنوان کاتالوگ آفلاین در Home نمایش داده می‌شوند.
      if (library.onlineMusics.isEmpty) {
        final offlineMusics = cache.cachedMusics;

        if (offlineMusics.isNotEmpty) {
          library.onlineMusics.assignAll(offlineMusics);
        }
      }
    } catch (_) {
      // حتی در صورت خطا، ورود به برنامه متوقف نمی‌شود.
      try {
        final offlineMusics = cache.cachedMusics;

        if (library.onlineMusics.isEmpty &&
            offlineMusics.isNotEmpty) {
          library.onlineMusics.assignAll(offlineMusics);
        }
      } catch (_) {}
    }

    if (!mounted) return;

    Get.offAllNamed(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.graphic_eq_rounded,
              size: 64,
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'پژواک',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            Text(
              _status,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
