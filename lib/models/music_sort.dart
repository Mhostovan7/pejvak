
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
    }
  }
}

class MusicSorter {
  static const String _persianAlphabet =
      'ابپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی';

  static List<MusicModel> sort({
    required List<MusicModel> songs,
    required MusicSortType type,
    List<CachedMusic> cachedItems = const [],
  }) {
    final result = List<MusicModel>.from(songs);

    // ترتیب دستی یعنی حفظ ترتیب ورودی؛
    // جابه‌جایی آهنگ‌های پلی‌لیست توسط منطق خود پلی‌لیست انجام می‌شود.
    if (type == MusicSortType.manual) {
      return result;
    }

    final cacheMap = {
      for (final item in cachedItems) item.musicId: item,
    };

    DateTime? dateOf(MusicModel music) {
      // برای آهنگ دانلودشده داخل برنامه، تاریخ CacheService معتبر است.
      final cachedDate = cacheMap[music.id]?.cachedAt;

      if (cachedDate != null) {
        return cachedDate;
      }

      // برای آهنگ‌های موجود در حافظه گوشی، تاریخ MediaStore استفاده می‌شود.
      return music.fileAddedAt;
    }

    int compareDates(
      DateTime? a,
      DateTime? b, {
      required bool newestFirst,
    }) {
      // موارد فاقد تاریخ در انتهای لیست قرار می‌گیرند.
      if (a == null && b == null) return 0;
      if (a == null) return 1;
      if (b == null) return -1;

      final comparison = a.compareTo(b);

      return newestFirst ? -comparison : comparison;
    }

    String normalizeText(String? value) {
      return (value ?? '')
          .toLowerCase()
          .replaceAll('ي', 'ی')
          .replaceAll('ى', 'ی')
          .replaceAll('ك', 'ک')
          .replaceAll('أ', 'ا')
          .replaceAll('إ', 'ا')
          .replaceAll('آ', 'ا')
          .replaceAll('ؤ', 'و')
          .replaceAll('ئ', 'ی')
          .replaceAll('ة', 'ه')
          .replaceAll('ۀ', 'ه')
          .replaceAll('\u0640', '')
          .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
          .replaceAll('\u200c', ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }

    int characterWeight(int rune) {
      final character = String.fromCharCode(rune);

      final persianIndex = _persianAlphabet.indexOf(character);

      if (persianIndex >= 0) {
        return 100 + persianIndex;
      }

      // فاصله
      if (rune == 32) return 0;

      // حروف انگلیسی
      if (rune >= 97 && rune <= 122) {
        return 1000 + rune - 97;
      }

      // اعداد انگلیسی
      if (rune >= 48 && rune <= 57) {
        return 2000 + rune - 48;
      }

      // اعداد فارسی
      if (rune >= 0x06F0 && rune <= 0x06F9) {
        return 2000 + rune - 0x06F0;
      }

      // اعداد عربی
      if (rune >= 0x0660 && rune <= 0x0669) {
        return 2000 + rune - 0x0660;
      }

      return 3000 + rune;
    }

    int compareText(String? a, String? b) {
      final left = normalizeText(a).runes.toList();
      final right = normalizeText(b).runes.toList();

      final minLength = left.length < right.length
          ? left.length
          : right.length;

      for (var i = 0; i < minLength; i++) {
        final comparison = characterWeight(left[i])
            .compareTo(characterWeight(right[i]));

        if (comparison != 0) {
          return comparison;
        }
      }

      return left.length.compareTo(right.length);
    }

    // مرتب‌سازی پایدار: مواردی که مقدار یکسان دارند ترتیب قبلی‌شان را حفظ می‌کنند.
    final indexedSongs = result.asMap().entries.toList();

    indexedSongs.sort((left, right) {
      final a = left.value;
      final b = right.value;

      int comparison;

      switch (type) {
        case MusicSortType.manual:
          comparison = 0;
          break;

        case MusicSortType.downloadNewest:
          comparison = compareDates(
            dateOf(a),
            dateOf(b),
            newestFirst: true,
          );
          break;

        case MusicSortType.downloadOldest:
          comparison = compareDates(
            dateOf(a),
            dateOf(b),
            newestFirst: false,
          );
          break;

        case MusicSortType.titleAZ:
          comparison = compareText(a.title, b.title);
          break;

        case MusicSortType.titleZA:
          comparison = compareText(b.title, a.title);
          break;

        case MusicSortType.artistAZ:
          comparison = compareText(a.artist, b.artist);
          break;

        case MusicSortType.artistZA:
          comparison = compareText(b.artist, a.artist);
          break;
      }

      if (comparison != 0) {
        return comparison;
      }

      return left.key.compareTo(right.key);
    });

    return indexedSongs
        .map((entry) => entry.value)
        .toList();
  }
}
