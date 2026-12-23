
import '../models/music_model.dart';
import '../services/cache_service.dart';

enum MusicSortType {
  manual,
  downloadNewest,
  downloadOldest,
  titleAZ,
  titleZA,
  artistAZ,
  artistZA,
  fileSizeLargest,
  fileSizeSmallest,
}

extension MusicSortTypeExtension on MusicSortType {
  String get title {
    switch (this) {
      case MusicSortType.manual:
        return 'ترتیب دستی';

      case MusicSortType.downloadNewest:
        return 'جدیدترین دانلودها';

      case MusicSortType.downloadOldest:
        return 'قدیمی‌ترین دانلودها';

      case MusicSortType.titleAZ:
        return 'نام آهنگ (الف تا ی)';

      case MusicSortType.titleZA:
        return 'نام آهنگ (ی تا الف)';

      case MusicSortType.artistAZ:
        return 'خواننده (الف تا ی)';

      case MusicSortType.artistZA:
        return 'خواننده (ی تا الف)';

      case MusicSortType.fileSizeLargest:
        return 'حجم فایل (بیشترین)';

      case MusicSortType.fileSizeSmallest:
        return 'حجم فایل (کمترین)';
    }
  }
}

class MusicSorter {
  static List<MusicModel> sort({
    required List<MusicModel> songs,
    required MusicSortType type,
    List<CachedMusic> cachedItems = const [],
  }) {
    final result = List<MusicModel>.from(songs);

    if (type == MusicSortType.manual) {
      return result;
    }

    final cacheMap = {
      for (final item in cachedItems) item.musicId: item,
    };

    int compareText(String? a, String? b) {
      return (a ?? '').toLowerCase().compareTo(
            (b ?? '').toLowerCase(),
          );
    }

    result.sort((a, b) {
      switch (type) {
        case MusicSortType.manual:
          return 0;

        case MusicSortType.downloadNewest:
          final dateA = cacheMap[a.id]?.cachedAt;
          final dateB = cacheMap[b.id]?.cachedAt;

          return (dateB ?? DateTime(2000))
              .compareTo(dateA ?? DateTime(2000));

        case MusicSortType.downloadOldest:
          final dateA = cacheMap[a.id]?.cachedAt;
          final dateB = cacheMap[b.id]?.cachedAt;

          return (dateA ?? DateTime(2000))
              .compareTo(dateB ?? DateTime(2000));

        case MusicSortType.titleAZ:
          return compareText(a.title, b.title);

        case MusicSortType.titleZA:
          return compareText(b.title, a.title);

        case MusicSortType.artistAZ:
          return compareText(a.artist, b.artist);

        case MusicSortType.artistZA:
          return compareText(b.artist, a.artist);

        case MusicSortType.fileSizeLargest:
          return (cacheMap[b.id]?.fileSize ?? 0)
              .compareTo(cacheMap[a.id]?.fileSize ?? 0);

        case MusicSortType.fileSizeSmallest:
          return (cacheMap[a.id]?.fileSize ?? 0)
              .compareTo(cacheMap[b.id]?.fileSize ?? 0);
      }
    });

    return result;
  }
}
