// ignore: unused_import
import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/music_model.dart';

class CachedMusic {
  final String musicId;
  final String filePath;
  final int fileSize;
  final DateTime cachedAt;

  final Map<String, dynamic> musicJson;

  const CachedMusic({
    required this.musicId,
    required this.filePath,
    required this.fileSize,
    required this.cachedAt,
    required this.musicJson,
  });

  MusicModel get music {
    return MusicModel.fromJson(
      musicJson,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'musicId': musicId,
      'filePath': filePath,
      'fileSize': fileSize,
      'cachedAt': cachedAt.toIso8601String(),
      'music': musicJson,
    };
  }

  factory CachedMusic.fromJson(
    Map<String, dynamic> json,
  ) {
    final musicRaw = json['music'];

    return CachedMusic(
      musicId:
          json['musicId']?.toString() ?? '',
      filePath:
          json['filePath']?.toString() ?? '',
      fileSize: json['fileSize'] is num
          ? (json['fileSize'] as num).toInt()
          : 0,
      cachedAt: DateTime.tryParse(
            json['cachedAt']?.toString() ?? '',
          ) ??
          DateTime.now(),
      musicJson: musicRaw is Map
          ? Map<String, dynamic>.from(
              musicRaw,
            )
          : <String, dynamic>{},
    );
  }
}

class CacheService extends GetxService {
  final GetStorage _box = GetStorage();

  final cachedItems = <CachedMusic>[].obs;

  /// IDs that are currently downloading.
  final downloadingIds = <String>{}.obs;

  /// Download progress per song from 0 to 1.
  final downloadProgress =
      <String, double>{}.obs;

  static const String _storageKey =
      'cached_music_items';

  Directory? _cacheDirectory;

  Future<CacheService> init() async {
    try {
      await _prepareDirectory();

      _loadSavedCache();

      await _removeMissingFiles();

      return this;
    } catch (_) {
      return this;
    }
  }

  Future<void> _prepareDirectory() async {
    try {
      final supportDirectory =
          await getApplicationSupportDirectory();

      final directory = Directory(
        '${supportDirectory.path}${Platform.pathSeparator}offline_music',
      );

      if (!await directory.exists()) {
        await directory.create(
          recursive: true,
        );
      }

      _cacheDirectory = directory;
    } catch (_) {
      _cacheDirectory = null;
    }
  }

  void _loadSavedCache() {
    try {
      final saved =
          _box.read(_storageKey);

      if (saved is! List) {
        return;
      }

      final result = <CachedMusic>[];

      for (final item in saved) {
        if (item is! Map) {
          continue;
        }

        try {
          final cached =
              CachedMusic.fromJson(
            Map<String, dynamic>.from(
              item,
            ),
          );

          if (cached.musicId.isNotEmpty &&
              cached.filePath.isNotEmpty) {
            result.add(cached);
          }
        } catch (_) {}
      }

      cachedItems.assignAll(
        result,
      );
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      await _box.write(
        _storageKey,
        cachedItems
            .map(
              (item) =>
                  item.toJson(),
            )
            .toList(),
      );
    } catch (_) {}
  }

  Future<void> _removeMissingFiles() async {
    try {
      final invalidIds = <String>[];

      for (final item in cachedItems) {
        final file = File(
          item.filePath,
        );

        if (!await file.exists()) {
          invalidIds.add(
            item.musicId,
          );
        }
      }

      if (invalidIds.isEmpty) {
        return;
      }

      cachedItems.removeWhere(
        (item) =>
            invalidIds.contains(
          item.musicId,
        ),
      );

      await _save();
    } catch (_) {}
  }

  bool isCached(
    String musicId,
  ) {
    return cachedItems.any(
      (item) =>
          item.musicId ==
          musicId,
    );
  }

  CachedMusic? getCachedItem(
    String musicId,
  ) {
    try {
      return cachedItems.firstWhere(
        (item) =>
            item.musicId ==
            musicId,
      );
    } catch (_) {
      return null;
    }
  }

  String? getCachedPath(
    String musicId,
  ) {
    return getCachedItem(
      musicId,
    )?.filePath;
  }

  Future<String?> getPlayableSource(
    MusicModel music,
  ) async {
    try {
      if (!music.isOnline) {
        return music.source;
      }

      final cached =
          getCachedItem(
        music.id,
      );

      if (cached == null) {
        return music.source;
      }

      final file = File(
        cached.filePath,
      );

      if (!await file.exists()) {
        await deleteCache(
          music.id,
        );

        return music.source;
      }

      return file.path;
    } catch (_) {
      return music.source;
    }
  }

  Future<bool> cacheMusic(
    MusicModel music,
  ) async {
    if (!music.isOnline) {
      return false;
    }

    if (music.source.trim().isEmpty) {
      return false;
    }

    if (isCached(music.id)) {
      return true;
    }

    if (downloadingIds.contains(
      music.id,
    )) {
      return false;
    }

    try {
      if (_cacheDirectory == null) {
        await _prepareDirectory();
      }

      final directory =
          _cacheDirectory;

      if (directory == null) {
        return false;
      }

      downloadingIds.add(
        music.id,
      );

      downloadProgress[music.id] =
          0;

      final extension =
          _getExtension(
        music.source,
      );

      final fileName =
          '${_safeFileName(music.id)}$extension';

      final file = File(
        '${directory.path}${Platform.pathSeparator}$fileName',
      );

      final request =
          http.Request(
        'GET',
        Uri.parse(
          music.source,
        ),
      );

      final response =
          await request.send();

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        return false;
      }

      final contentLength =
          response.contentLength ?? 0;

      final sink =
          file.openWrite();

      var received = 0;

      try {
        await for (final chunk
            in response.stream) {
          sink.add(chunk);

          received += chunk.length;

          if (contentLength > 0) {
            final progress =
                received /
                    contentLength;

            downloadProgress[
                    music.id] =
                progress.clamp(
              0.0,
              1.0,
            );
          }
        }

        await sink.flush();
      } finally {
        await sink.close();
      }

      if (!await file.exists()) {
        return false;
      }

      final fileSize =
          await file.length();

      if (fileSize <= 0) {
        try {
          await file.delete();
        } catch (_) {}

        return false;
      }

      final cached =
          CachedMusic(
        musicId: music.id,
        filePath: file.path,
        fileSize: fileSize,
        cachedAt: DateTime.now(),
        musicJson:
            music.toJson(),
      );

      cachedItems.removeWhere(
        (item) =>
            item.musicId ==
            music.id,
      );

      cachedItems.add(
        cached,
      );

      await _save();

      downloadProgress[
              music.id] =
          1;

      return true;
    } catch (_) {
      return false;
    } finally {
      downloadingIds.remove(
        music.id,
      );

      Future.delayed(
        const Duration(
          seconds: 1,
        ),
        () {
          downloadProgress.remove(
            music.id,
          );
        },
      );
    }
  }

  Future<void> deleteCache(
    String musicId,
  ) async {
    try {
      final item =
          getCachedItem(
        musicId,
      );

      if (item != null) {
        final file = File(
          item.filePath,
        );

        if (await file.exists()) {
          await file.delete();
        }
      }

      cachedItems.removeWhere(
        (item) =>
            item.musicId ==
            musicId,
      );

      downloadProgress.remove(
        musicId,
      );

      downloadingIds.remove(
        musicId,
      );

      await _save();
    } catch (_) {}
  }

  Future<void> clearCache() async {
    try {
      for (final item
          in List<CachedMusic>.from(
        cachedItems,
      )) {
        try {
          final file = File(
            item.filePath,
          );

          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }

      cachedItems.clear();
      downloadProgress.clear();
      downloadingIds.clear();

      await _save();
    } catch (_) {}
  }

  List<MusicModel> get cachedMusics {
    final result = <MusicModel>[];

    for (final cached
        in cachedItems) {
      try {
        result.add(
          cached.music,
        );
      } catch (_) {}
    }

    return result;
  }

  int get totalCacheBytes {
    var total = 0;

    for (final item
        in cachedItems) {
      total += item.fileSize;
    }

    return total;
  }

  String get formattedCacheSize {
    final bytes =
        totalCacheBytes;

    if (bytes < 1024) {
      return '$bytes B';
    }

    final kb =
        bytes / 1024;

    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }

    final mb =
        kb / 1024;

    if (mb < 1024) {
      return '${mb.toStringAsFixed(1)} MB';
    }

    final gb =
        mb / 1024;

    return '${gb.toStringAsFixed(2)} GB';
  }

  bool isDownloading(
    String musicId,
  ) {
    return downloadingIds.contains(
      musicId,
    );
  }

  double progressOf(
    String musicId,
  ) {
    return downloadProgress[
            musicId] ??
        0;
  }

  String _getExtension(
    String url,
  ) {
    try {
      final uri = Uri.parse(
        url,
      );

      final path =
          uri.path.toLowerCase();

      const supported = [
        '.mp3',
        '.m4a',
        '.aac',
        '.ogg',
        '.opus',
        '.wav',
        '.flac',
      ];

      for (final extension
          in supported) {
        if (path.endsWith(
          extension,
        )) {
          return extension;
        }
      }

      return '.audio';
    } catch (_) {
      return '.audio';
    }
  }

  String _safeFileName(
    String value,
  ) {
    return value.replaceAll(
      RegExp(
        r'[^a-zA-Z0-9_\-]',
      ),
      '_',
    );
  }
}