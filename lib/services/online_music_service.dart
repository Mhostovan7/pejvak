
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/music_model.dart';

class OnlineMusicService {
  static const String folderUrl =
      'https://my.uupload.ir/f/mhostovan/Music';

  static const String jsonFileName = 'musics.json';

  static const String _cacheDirectory = 'pejvak/catalog';
  static const String bundledCatalogAsset =
    'assets/data/musics.json';

  static const Duration _folderTimeout = Duration(seconds: 12);
  static const Duration _jsonTimeout = Duration(minutes: 2);

  static const int _maxAttempts = 2;

  Future<List<MusicModel>> loadBundledMusics() async {
  try {
    debugPrint('Pejvak Online: Loading bundled catalog.');

    final rawJson = await rootBundle.loadString(
      bundledCatalogAsset,
    );

    final musics = _parseMusicJson(rawJson);

    debugPrint(
      'Pejvak Online: Loaded ${musics.length} songs from bundled catalog.',
    );

    return musics;
  } catch (e) {
    debugPrint(
      'Pejvak Online: Bundled catalog loading failed: $e',
    );

    return [];
  }
}

  Future<File> _getCacheFile() async {
    final directory = await getApplicationSupportDirectory();

    final catalogDirectory = Directory(
      '${directory.path}${Platform.pathSeparator}$_cacheDirectory',
    );

    if (!await catalogDirectory.exists()) {
      await catalogDirectory.create(recursive: true);
    }

    return File(
      '${catalogDirectory.path}${Platform.pathSeparator}$jsonFileName',
    );
  }

  // ---------------------------------------------------------------------------
  // LOCAL CACHE
  // ---------------------------------------------------------------------------

  Future<List<MusicModel>> loadCachedMusics() async {
    try {
      final file = await _getCacheFile();

      if (!await file.exists()) {
        debugPrint('Pejvak Online: No local catalog found.');
        return [];
      }

      final rawJson = await file.readAsString(encoding: utf8);
      final musics = _parseMusicJson(rawJson);

      debugPrint(
        'Pejvak Online: Loaded ${musics.length} songs from local JSON cache.',
      );

      return musics;
    } catch (e) {
      debugPrint('Pejvak Online: Cache read failed: $e');
      return [];
    }
  }

  /// Moves the validated downloaded file into the cache location.
  /// The existing cache is not touched until JSON validation succeeds.
  Future<void> _saveDownloadedFile(File downloadedFile) async {
    try {
      final cacheFile = await _getCacheFile();

      try {
        await downloadedFile.rename(cacheFile.path);
      } catch (_) {
        // Fallback when the filesystem cannot replace an existing file.
        await downloadedFile.copy(cacheFile.path);
        await downloadedFile.delete();
      }

      debugPrint(
        'Pejvak Online: Latest musics.json saved successfully.',
      );
    } catch (e) {
      debugPrint('Pejvak Online: Cache write failed: $e');

      try {
        if (await downloadedFile.exists()) {
          await downloadedFile.delete();
        }
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------------
  // ONLINE REFRESH
  // ---------------------------------------------------------------------------

  /// Resolves the current Uupload URL, downloads the file to disk,
  /// then reads and validates the downloaded file.
  Future<List<MusicModel>> refreshOnlineMusics() async {
    final jsonUrl = await getUuploadUrl(jsonFileName);

    if (jsonUrl.isEmpty) {
      throw Exception(
        'Could not find $jsonFileName in Uupload folder.',
      );
    }

    debugPrint('Pejvak Online: Current JSON link resolved.');

    // Download the file directly to temporary storage.
    final downloadedFile = await _downloadJsonWithRetry(jsonUrl);

    try {
      debugPrint('Pejvak Online: Reading downloaded JSON file.');

      // Read only after the download has completely finished.
      final rawJson = await downloadedFile.readAsString(
        encoding: utf8,
      );

      final musics = _parseMusicJson(rawJson);

      // Replace the previous cache only after successful validation.
      await _saveDownloadedFile(downloadedFile);

      debugPrint(
        'Pejvak Online: Updated catalog with ${musics.length} songs.',
      );

      return musics;
    } catch (e) {
      debugPrint('Pejvak Online: Downloaded JSON validation failed: $e');

      try {
        if (await downloadedFile.exists()) {
          await downloadedFile.delete();
        }
      } catch (_) {}

      rethrow;
    }
  }

  /// Kept for compatibility with existing callers.
  Future<List<MusicModel>> fetchOnlineMusics() {
    return refreshOnlineMusics();
  }

  // ---------------------------------------------------------------------------
  // STREAMED JSON DOWNLOAD
  // ---------------------------------------------------------------------------

  Future<File> _downloadJsonWithRetry(String url) async {
    Object? lastError;

    for (int attempt = 1; attempt <= _maxAttempts; attempt++) {
      final client = http.Client();

      IOSink? sink;
      File? tempFile;

      try {
        final cacheFile = await _getCacheFile();

        tempFile = File('${cacheFile.path}.download');

        // Remove an incomplete file from a previous attempt.
        if (await tempFile.exists()) {
          await tempFile.delete();
        }

        debugPrint(
          'Pejvak Online: JSON download $attempt/$_maxAttempts',
        );

        final request = http.Request(
          'GET',
          Uri.parse(url),
        );

        request.headers.addAll({
          'Accept': 'application/octet-stream, */*',
          'Cache-Control': 'no-cache',
        });

        // Wait for response headers.
        final response = await client
            .send(request)
            .timeout(_jsonTimeout);

        if (response.statusCode < 200 ||
            response.statusCode >= 300) {
          throw Exception(
            'JSON HTTP ${response.statusCode}',
          );
        }

        debugPrint(
          'Pejvak Online: Download response received. '
          'HTTP ${response.statusCode}, '
          'expected bytes: ${response.contentLength ?? 'unknown'}',
        );

        // Open a temporary file for streamed writing.
        final output = tempFile.openWrite(
          mode: FileMode.write,
        );

        sink = output;

        var downloadedBytes = 0;

        // Count bytes while forwarding each received chunk to the file.
        final countedStream = response.stream
            .timeout(_jsonTimeout)
            .map((chunk) {
          downloadedBytes += chunk.length;
          return chunk;
        });

        await output.addStream(countedStream);
        await output.flush();
        await output.close();

        sink = null;

        if (downloadedBytes == 0) {
          throw Exception('Downloaded JSON file is empty.');
        }

        debugPrint(
          'Pejvak Online: Download completed. '
          '$downloadedBytes bytes received.',
        );

        return tempFile;
      } catch (e) {
        lastError = e;

        // Stop the connection before cleaning up the temporary file.
        client.close();

        if (sink != null) {
          try {
            await sink.close();
          } catch (_) {}
        }

        if (tempFile != null) {
          try {
            if (await tempFile.exists()) {
              await tempFile.delete();
            }
          } catch (_) {}
        }

        debugPrint(
          'Pejvak Online: JSON attempt $attempt failed: $e',
        );

        if (attempt < _maxAttempts) {
          await Future.delayed(
            Duration(milliseconds: 800 * attempt),
          );
        }
      } finally {
        client.close();
      }
    }

    throw Exception(
      'JSON download failed: $lastError',
    );
  }

  // ---------------------------------------------------------------------------
  // JSON PARSER
  // ---------------------------------------------------------------------------

  List<MusicModel> _parseMusicJson(String rawJson) {
    final cleanedJson = rawJson
        .trim()
        .replaceFirst('\uFEFF', '');

    final decoded = jsonDecode(cleanedJson);

    List<dynamic> rawList;

    if (decoded is List) {
      rawList = decoded;
    } else if (decoded is Map) {
      final musics = decoded['musics'];

      if (musics is! List) {
        throw const FormatException(
          'The JSON does not contain a valid musics list.',
        );
      }

      rawList = musics;
    } else {
      throw const FormatException(
        'Unexpected catalog JSON structure.',
      );
    }

    final result = <MusicModel>[];

    for (final raw in rawList) {
      if (raw is! Map) continue;

      try {
        final music = MusicModel.fromJson(
          Map<String, dynamic>.from(raw),
        );

        if (music.source.trim().isNotEmpty) {
          result.add(music);
        }
      } catch (e) {
        debugPrint(
          'Pejvak Online: Invalid music item: $e',
        );
      }
    }

    if (result.isEmpty) {
      throw const FormatException(
        'No valid music entries found.',
      );
    }

    return result;
  }

  // ---------------------------------------------------------------------------
  // UUPLOAD LINK RESOLUTION
  // ---------------------------------------------------------------------------

  Future<String> getUuploadUrl(String name) async {
    for (int attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        debugPrint(
          'Pejvak Online: Reading Uupload folder $attempt/$_maxAttempts',
        );

        final html = await fetchWholeTxt(folderUrl);

        if (html.isEmpty) {
          throw Exception('Uupload folder returned empty HTML.');
        }

        final resolvedUrl = _extractMatchingUrl(html, name);

        if (resolvedUrl.isNotEmpty) {
          debugPrint(
            'Pejvak Online: JSON link found in folder HTML.',
          );

          return resolvedUrl;
        }

        throw Exception('$name not found in Uupload folder.');
      } catch (e) {
        debugPrint(
          'Pejvak Online: Folder attempt $attempt failed: $e',
        );

        if (attempt < _maxAttempts) {
          await Future.delayed(
            const Duration(milliseconds: 800),
          );
        }
      }
    }

    return '';
  }

  String _extractMatchingUrl(String html, String name) {
    final decodedHtml = _decodeHtml(html);

    final matches = RegExp(
      r"""https?://[^\s"'<>]+""",
      caseSensitive: false,
    ).allMatches(decodedHtml);

    for (final match in matches) {
      final url = _cleanUrl(match.group(0) ?? '');

      if (_isMatchingUuploadUrl(url, name)) {
        return url;
      }
    }

    // Additional fallback for URLs embedded in quoted attributes.
    for (final piece in decodedHtml.split('"')) {
      final url = _cleanUrl(piece);

      if (_isMatchingUuploadUrl(url, name)) {
        return url;
      }
    }

    return '';
  }

  bool _isMatchingUuploadUrl(
    String url,
    String name,
  ) {
    final uri = Uri.tryParse(url);

    if (uri == null) return false;

    final host = uri.host.toLowerCase();

    final validHost = host == 'uupload.ir' ||
        host.endsWith('.uupload.ir');

    if (!validHost) return false;

    if (!uri.path.toLowerCase().contains('/files/')) {
      return false;
    }

    if (uri.pathSegments.isEmpty) {
      return false;
    }

    final fileName = Uri.decodeComponent(
      uri.pathSegments.last,
    ).toLowerCase();

    return fileName.contains(name.toLowerCase());
  }

  String _cleanUrl(String value) {
    var url = _decodeHtml(value.trim());

    // Remove punctuation sometimes attached to extracted URLs.
    while (url.isNotEmpty &&
        '),;'.contains(url[url.length - 1])) {
      url = url.substring(0, url.length - 1);
    }

    return url;
  }

  // ---------------------------------------------------------------------------
  // FOLDER HTML REQUEST
  // ---------------------------------------------------------------------------

  Future<String> fetchWholeTxt(String url) async {
    try {
      final response = await http
          .get(
            Uri.parse(url),
            headers: const {
              'Accept': 'text/html',
            },
          )
          .timeout(_folderTimeout);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw Exception(
          'Folder HTTP ${response.statusCode}',
        );
      }

      return utf8.decode(
        response.bodyBytes,
        allowMalformed: true,
      );
    } catch (e) {
      debugPrint(
        'Pejvak Online: Folder request error: $e',
      );

      return '';
    }
  }

  // ---------------------------------------------------------------------------
  // HTML DECODER
  // ---------------------------------------------------------------------------

  String _decodeHtml(String value) {
    return value
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x2F;', '/')
        .replaceAll('&#47;', '/')
        .replaceAll(r'\/', '/');
  }
}
