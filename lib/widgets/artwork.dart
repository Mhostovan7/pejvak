import 'package:flutter/material.dart';

import '../models/music_model.dart';
import '../services/lazy_music_metadata_service.dart';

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

  MusicModel get music =>
      _loadedMusic ?? widget.music;

  @override
  void initState() {
    super.initState();

    LazyMusicMetadataService.instance
        .markVisible(widget.music);

    _loadMetadataIfNeeded();
  }

  @override
  void didUpdateWidget(
    covariant Artwork oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.music.source !=
        widget.music.source) {
      LazyMusicMetadataService.instance
          .markInvisible(oldWidget.music);

      LazyMusicMetadataService.instance
          .markVisible(widget.music);

      _loadedMusic = null;
      _loading = false;

      _loadMetadataIfNeeded();
    }
  }

  @override
  void dispose() {
    LazyMusicMetadataService.instance
        .markInvisible(widget.music);

    super.dispose();
  }

  Future<void> _loadMetadataIfNeeded() async {
    try {
      if (_loading) {
        return;
      }

      if (!widget.music.isOnline) {
        return;
      }

      if (_hasArtwork(widget.music)) {
        return;
      }

      _loading = true;

      final requestedSource =
          widget.music.source;

      final enriched =
          await LazyMusicMetadataService
              .instance
              .load(
        widget.music,
      );

      if (!mounted) {
        return;
      }

      // ممکنه در حین لود، این Artwork برای
      // موزیک دیگری reuse شده باشد.
      if (widget.music.source !=
          requestedSource) {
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

  bool _hasArtwork(
    MusicModel music,
  ) {
    final cover =
        music.coverUrl?.trim() ?? '';

    if (cover.isNotEmpty) {
      return true;
    }

    final bytes =
        music.artworkBytes;

    return bytes != null &&
        bytes.isNotEmpty;
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return ClipRRect(
      borderRadius:
          BorderRadius.circular(
        widget.radius,
      ),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: _buildArtwork(
          context,
        ),
      ),
    );
  }

  Widget _buildArtwork(
    BuildContext context,
  ) {
    final current = music;

    final coverUrl =
        current.coverUrl?.trim() ?? '';

    // JSON cover first
    if (coverUrl.isNotEmpty) {
      return Image.network(
        coverUrl,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (
          context,
          error,
          stackTrace,
        ) {
          return _embeddedOrFallback(
            context,
          );
        },
      );
    }

    return _embeddedOrFallback(
      context,
    );
  }

  Widget _embeddedOrFallback(
    BuildContext context,
  ) {
    final bytes =
        music.artworkBytes;

    if (bytes != null &&
        bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (
          context,
          error,
          stackTrace,
        ) {
          return _fallback(
            context,
          );
        },
      );
    }

    return _fallback(
      context,
    );
  }

  Widget _fallback(
    BuildContext context,
  ) {
    final scheme =
        Theme.of(context)
            .colorScheme;

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin:
              Alignment.topLeft,
          end:
              Alignment.bottomRight,
          colors: [
            scheme.primaryContainer,
            scheme.tertiaryContainer,
          ],
        ),
      ),
      alignment:
          Alignment.center,
      child: Icon(
        Icons.music_note_rounded,
        size: widget.size * .32,
        color:
            scheme.onPrimaryContainer,
      ),
    );
  }
}