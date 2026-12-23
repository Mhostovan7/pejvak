import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/music_model.dart';

class OnlineMusicService {
  static const String folderUrl =
      'https://my.uupload.ir/f/mhostovan/Music';

  static const String jsonFileName = 'musics';

  static const String directJsonUrl = '';

  Future<List<MusicModel>> fetchOnlineMusics() async {
    try {
      final jsonUrl = directJsonUrl.trim().isNotEmpty
          ? directJsonUrl.trim()
          : await getUuploadUrl(jsonFileName);

      if (jsonUrl.isEmpty) {
        return [];
      }

      final response = await http.get(
        Uri.parse(jsonUrl),
        headers: const {
          'Cache-Control': 'no-cache',
        },
      );

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        return [];
      }

      final decoded = jsonDecode(
        utf8.decode(
          response.bodyBytes,
        ),
      );

      List<dynamic> rawList;

      if (decoded is List) {
        rawList = decoded;
      } else if (decoded is Map<String, dynamic>) {
        final musics = decoded['musics'];

        rawList = musics is List
            ? musics
            : [];
      } else {
        rawList = [];
      }

      final result = <MusicModel>[];

      for (final raw in rawList) {
        if (raw is! Map) {
          continue;
        }

        try {
          final json =
              Map<String, dynamic>.from(raw);

          final music =
              MusicModel.fromJson(json);

          if (music.source.trim().isEmpty) {
            continue;
          }

          result.add(music);
        } catch (_) {}
      }

      return result;
    } catch (_) {
      return [];
    }
  }

  Future<String> getUuploadUrl(
    String name,
  ) async {
    try {
      final html =
          await fetchWholeTxt(
        folderUrl,
      );

      if (html.isEmpty) {
        return '';
      }

      final matches = RegExp(
        "https?://[^\\\"'<> ]+",
        caseSensitive: false,
      ).allMatches(html);

      for (final match in matches) {
        var url =
            match.group(0) ?? '';

        url = _decodeHtml(url);

        if (_isMatchingUuploadUrl(
          url,
          name,
        )) {
          return url;
        }
      }

      final pieces = html.split('"');

      for (final piece in pieces) {
        final url =
            _decodeHtml(piece);

        if (_isMatchingUuploadUrl(
          url,
          name,
        )) {
          return url;
        }
      }

      return '';
    } catch (_) {
      return '';
    }
  }

  bool _isMatchingUuploadUrl(
    String url,
    String name,
  ) {
    if (!url.contains(
      'uupload.ir/files/',
    )) {
      return false;
    }

    return url
        .toLowerCase()
        .contains(
          name.toLowerCase(),
        );
  }

  Future<String> fetchWholeTxt(
    String url,
  ) async {
    try {
      final response =
          await http.get(
        Uri.parse(url),
      );

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        return '';
      }

      return utf8.decode(
        response.bodyBytes,
        allowMalformed: true,
      );
    } catch (_) {
      return '';
    }
  }

  String _decodeHtml(
    String value,
  ) {
    return value
        .replaceAll(
          '&amp;',
          '&',
        )
        .replaceAll(
          '&#x2F;',
          '/',
        )
        .replaceAll(
          '&#47;',
          '/',
        )
        .replaceAll(
          '\\/',
          '/',
        );
  }
}