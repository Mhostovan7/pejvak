import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/music_model.dart';
import '../services/lazy_music_metadata_service.dart';
import '../services/local_music_service.dart';

class Artwork extends StatefulWidget {
  final MusicModel music;
  final double size;
  final double radius;

  const Artwork({
    super.key,
    required this.music,
    required this.size,
    this.radius = 18,
  });

  @override
  State<Artwork> createState() => _ArtworkState();
}

class _ArtworkState extends State<Artwork> {
  MusicModel? _loadedMusic;

  bool _loading = false;

  MusicModel get music => _loadedMusic ?? widget.music;

  @override
  void initState() {
    super.initState();

    if (widget.music.isOnline) {
      LazyMusicMetadataService.instance.markVisible(widget.music);
    }

    _loadMetadataIfNeeded();
  }

  @override
  void didUpdateWidget(covariant Artwork oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.music.source != widget.music.source) {
      if (oldWidget.music.isOnline) {
        LazyMusicMetadataService.instance.markInvisible(oldWidget.music);
      }

      if (widget.music.isOnline) {
        LazyMusicMetadataService.instance.markVisible(widget.music);
      }

      _loadedMusic = null;
      _loading = false;

      _loadMetadataIfNeeded();
    }
  }

  @override
  void dispose() {
    if (widget.music.isOnline) {
      LazyMusicMetadataService.instance.markInvisible(widget.music);
    }

    super.dispose();
  }

  Future<void> _loadMetadataIfNeeded() async {
    try {
      if (_loading) {
        return;
      }

      if (_hasArtwork(widget.music)) {
        return;
      }

      if (widget.music.isDevice) {
        final localAudioId = widget.music.localAudioId;

        if (localAudioId == null) {
          return;
        }

        _loading = true;

        final requestedSource = widget.music.source;
        final bytes = await _DeviceArtworkCache.load(localAudioId);

        if (!mounted || bytes == null || bytes.isEmpty) {
          return;
        }

        // The list cell may have been reused for another track during loading.
        if (widget.music.source != requestedSource) {
          return;
        }

        setState(() {
          _loadedMusic = widget.music.copyWith(
            artworkBytes: bytes,
          );
        });

        return;
      }

      if (!widget.music.isOnline) {
        return;
      }

      _loading = true;

      final requestedSource = widget.music.source;

      final enriched = await LazyMusicMetadataService.instance.load(
        widget.music,
      );

      if (!mounted) {
        return;
      }

      // ممکنه در حین لود، این Artwork برای موزیک دیگری reuse شده باشد.
      if (widget.music.source != requestedSource) {
        return;
      }

      setState(() {
        _loadedMusic = enriched;
      });
    } catch (_) {
      // fallback artwork stays visible
    } finally {
      _loading = false;
    }
  }

  bool _hasArtwork(MusicModel music) {
    final cover = music.coverUrl?.trim() ?? '';

    if (cover.isNotEmpty) {
      return true;
    }

    final bytes = music.artworkBytes;

    return bytes != null && bytes.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: _buildArtwork(context),
      ),
    );
  }

  Widget _buildArtwork(BuildContext context) {
    final current = music;

    final coverUrl = current.coverUrl?.trim() ?? '';

    // JSON cover first
    if (coverUrl.isNotEmpty) {
      return Image.network(
        coverUrl,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) {
          return _embeddedOrFallback(context);
        },
      );
    }

    return _embeddedOrFallback(context);
  }

  Widget _embeddedOrFallback(BuildContext context) {
    final bytes = music.artworkBytes;

    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) {
          return _fallback(context);
        },
      );
    }

    return _fallback(context);
  }

  Widget _fallback(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer,
            scheme.tertiaryContainer,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.music_note_rounded,
        size: widget.size * .32,
        color: scheme.onPrimaryContainer,
      ),
    );
  }
}

/// Lazy, deduplicated, bounded in-memory cache for device audio artwork.
class _DeviceArtworkCache {
  static const int _maxMemoryEntries = 48;
  static const int _maxConcurrentRequests = 3;

  static final Map<int, Uint8List?> _memory = {};
  static final Map<int, Future<Uint8List?>> _pending = {};
  static final List<Completer<void>> _waiters = [];
  static int _activeRequests = 0;

  static Future<Uint8List?> load(int audioId) {
    if (_memory.containsKey(audioId)) {
      return Future.value(_memory[audioId]);
    }

    final existing = _pending[audioId];

    if (existing != null) {
      return existing;
    }

    final future = _loadAndCache(audioId);
    _pending[audioId] = future;

    return future.whenComplete(() {
      _pending.remove(audioId);
    });
  }

  static Future<Uint8List?> _loadAndCache(int audioId) async {
    Uint8List? bytes;

    await _acquireRequestSlot();

    try {
      bytes = await LocalMusicService().fetchDeviceArtwork(audioId);
    } catch (_) {
      bytes = null;
    } finally {
      _releaseRequestSlot();
    }

    // Cache null too, so tracks without artwork are not queried repeatedly
    // while navigating and scrolling during this app session.
    _remember(audioId, bytes);

    return bytes;
  }

  static Future<void> _acquireRequestSlot() async {
    if (_activeRequests < _maxConcurrentRequests) {
      _activeRequests++;
      return;
    }

    final waiter = Completer<void>();
    _waiters.add(waiter);
    await waiter.future;
  }

  static void _releaseRequestSlot() {
    if (_waiters.isNotEmpty) {
      final next = _waiters.removeAt(0);
      next.complete();
      return;
    }

    _activeRequests--;
  }

  static void _remember(int audioId, Uint8List? bytes) {
    _memory.remove(audioId);
    _memory[audioId] = bytes;

    // Avoid keeping hundreds of image byte arrays in RAM.
    while (_memory.length > _maxMemoryEntries) {
      _memory.remove(_memory.keys.first);
    }
  }
}
