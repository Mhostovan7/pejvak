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

        final dateAdded = _readInt(data['dateAdded']);

        final addedAt = dateAdded != null && dateAdded > 0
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

            addedAt: addedAt,

            sourceType: MusicSourceType.device,

            localAudioId: localId,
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