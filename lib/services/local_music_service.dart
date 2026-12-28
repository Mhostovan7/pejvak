import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/music_model.dart';

class LocalMusicService {
  static const MethodChannel _channel = MethodChannel(
    'pejvak/device_music',
  );

  Future<bool> requestPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'requestAudioPermission',
      );

      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Pejvak permission error: ${e.message}');
      return false;
    } on MissingPluginException {
      debugPrint('Pejvak: MethodChannel not registered.');
      return false;
    }
  }

  /// Returns artwork bytes for one MediaStore audio ID.
  /// This is called lazily by Artwork widgets, not during the initial scan.
  Future<Uint8List?> fetchDeviceArtwork(int localAudioId) async {
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'getDeviceMusicArtwork',
        {'audioId': localAudioId},
      );

      if (bytes == null || bytes.isEmpty) {
        return null;
      }

      return bytes;
    } on PlatformException catch (e) {
      debugPrint('Pejvak artwork error ($localAudioId): ${e.message}');
      return null;
    } on MissingPluginException {
      debugPrint('Pejvak: Artwork MethodChannel not registered.');
      return null;
    } catch (e) {
      debugPrint('Pejvak artwork load failed ($localAudioId): $e');
      return null;
    }
  }

  Future<List<MusicModel>> fetchDeviceMusics() async {
    try {
      final granted = await requestPermission();

      if (!granted) {
        debugPrint('Pejvak: Audio permission denied.');
        return [];
      }

      final rawMusics = await _channel.invokeMethod<List<dynamic>>(
        'queryDeviceMusics',
      );

      final result = <MusicModel>[];

      for (final item in rawMusics ?? []) {
        if (item is! Map) continue;

        final data = Map<String, dynamic>.from(item);

        final localId = _readInt(data['id']);
        final source = _readText(data['uri']);

        if (localId == null || source.isEmpty) {
          continue;
        }

        // MediaStore DATE_ADDED is Unix timestamp in seconds.
        final dateAdded = _readInt(data['dateAdded']);

        final fileAddedAt = dateAdded != null && dateAdded > 0
            ? DateTime.fromMillisecondsSinceEpoch(
                dateAdded * 1000,
              )
            : null;

        final year = _readInt(data['year']);

        result.add(
          MusicModel(
            id: 'device_$localId',

            title: _readText(
              data['title'],
              fallback: 'Unknown track',
            ),

            artist: _readText(
              data['artist'],
              fallback: 'Unknown artist',
            ),

            album: _readNullableText(data['album']),

            source: source,

            durationMs: _readInt(data['durationMs']),

            releaseYear: year != null && year > 0
                ? year
                : null,

            // Device file date, used for download-date sorting.
            fileAddedAt: fileAddedAt,

            sourceType: MusicSourceType.device,

            localAudioId: localId,

            folderPath: _readNullableText(data['folderPath']),
          ),
        );
      }

      debugPrint(
        'Pejvak: Found ${result.length} device music files.',
      );

      for (final music in result.take(5)) {
        debugPrint(
          'Pejvak: ${music.title} - ${music.artist}',
        );
      }

      final folderCounts = <String, int>{};

      for (final music in result) {
        final path = music.folderPath?.trim();

        final folder = path == null || path.isEmpty
            ? 'بدون پوشه'
            : path;

        folderCounts.update(
          folder,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }

      debugPrint(
        'Pejvak: Found ${folderCounts.length} device folders.',
      );

      for (final entry in folderCounts.entries.take(15)) {
        debugPrint(
          'Pejvak folder: ${entry.key} (${entry.value} songs)',
        );
      }

      return result;
    } on PlatformException catch (e) {
      debugPrint('Pejvak MediaStore error: ${e.message}');
      return [];
    } on MissingPluginException {
      debugPrint('Pejvak: MediaStore channel unavailable.');
      return [];
    } catch (e) {
      debugPrint('Pejvak device scan error: $e');
      return [];
    }
  }

  String _readText(
    dynamic value, {
    String fallback = '',
  }) {
    final text = value?.toString().trim() ?? '';

    if (text.isEmpty || text == '<unknown>') {
      return fallback;
    }

    return text;
  }

  String? _readNullableText(dynamic value) {
    final text = _readText(value);

    return text.isEmpty ? null : text;
  }

  int? _readInt(dynamic value) {
    if (value is int) return value;

    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '');
  }
}
