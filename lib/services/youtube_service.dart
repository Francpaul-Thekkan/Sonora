import 'dart:io';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/apollo_models.dart';

class _CachedStream {
  final Uri uri;
  final DateTime fetchedAt;

  _CachedStream(this.uri, this.fetchedAt);

  bool get isFresh => DateTime.now().difference(fetchedAt).inMinutes < 25;
}

/// Resolves YouTube searches, audio/video streams, and offline audio downloads.
class YouTubeService {
  final YoutubeExplode _yt = YoutubeExplode();
  final Map<String, _CachedStream> _audioCache = {};
  final Map<String, _CachedStream> _videoCache = {};

  Future<List<TrackItem>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final results = await _yt.search.search(trimmed);
    return results.take(25).map((v) {
      final dur = v.duration;
      final durStr = dur == null
          ? ''
          : '${dur.inMinutes}:${(dur.inSeconds % 60).toString().padLeft(2, '0')}';
      final subtitle = durStr.isEmpty ? v.author : '${v.author} • $durStr';
      return TrackItem(
        id: v.id.value,
        title: v.title,
        subtitle: subtitle,
        imageUrl: v.thumbnails.highResUrl,
        type: 'song',
      );
    }).toList();
  }

  Future<AudioOnlyStreamInfo> _pickBestAudioStream(
    String videoId, {
    bool highQuality = true,
  }) async {
    final manifest = await _yt.videos.streamsClient.getManifest(videoId);
    final audioStreams = manifest.audioOnly.toList()
      ..sort((a, b) => a.bitrate.compareTo(b.bitrate));
    if (audioStreams.isEmpty) {
      throw StateError('No audio-only stream available for $videoId');
    }
    // Prefer MP4/AAC on iOS AVPlayer for maximum hardware-decode stability.
    final mp4Audio = audioStreams
        .where((s) => s.container.name.toLowerCase() == 'mp4')
        .toList();
    final pool = mp4Audio.isNotEmpty ? mp4Audio : audioStreams;
    return highQuality ? pool.last : pool.first;
  }

  Future<Uri> resolveAudioUri(String videoId, {bool highQuality = true}) async {
    final cached = _audioCache[videoId];
    if (cached != null && cached.isFresh) {
      return cached.uri;
    }

    try {
      final chosen = await _pickBestAudioStream(videoId, highQuality: highQuality);
      _audioCache[videoId] = _CachedStream(chosen.url, DateTime.now());
      return chosen.url;
    } catch (_) {
      final muxed = await resolveMuxedVideoUri(videoId, highQuality: highQuality);
      return muxed;
    }
  }

  Future<Uri> resolveMuxedVideoUri(
    String videoId, {
    bool highQuality = true,
  }) async {
    final cached = _videoCache[videoId];
    if (cached != null && cached.isFresh) {
      return cached.uri;
    }
    final manifest = await _yt.videos.streamsClient.getManifest(videoId);
    final muxed = manifest.muxed.toList()
      ..sort((a, b) => a.bitrate.compareTo(b.bitrate));
    if (muxed.isEmpty) {
      throw StateError('No video stream available for $videoId');
    }
    final mp4 = muxed
        .where((s) => s.container.name.toLowerCase() == 'mp4')
        .toList();
    final pool = mp4.isNotEmpty ? mp4 : muxed;
    final chosen = highQuality ? pool.last : pool.first;
    _videoCache[videoId] = _CachedStream(chosen.url, DateTime.now());
    return chosen.url;
  }

  Future<File> downloadAudio(
    String videoId,
    File targetFile, {
    bool highQuality = true,
    void Function(double progress)? onProgress,
  }) async {
    final streamInfo =
        await _pickBestAudioStream(videoId, highQuality: highQuality);
    final totalBytes = streamInfo.size.totalBytes;
    final stream = _yt.videos.streamsClient.get(streamInfo);

    await targetFile.parent.create(recursive: true);
    final temp = File('${targetFile.path}.part');
    final sink = temp.openWrite();
    var received = 0;
    try {
      await for (final chunk in stream) {
        sink.add(chunk);
        received += chunk.length;
        if (totalBytes > 0 && onProgress != null) {
          onProgress((received / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      return await temp.rename(targetFile.path);
    } catch (e) {
      await sink.close();
      if (await temp.exists()) await temp.delete();
      rethrow;
    }
  }

  void invalidateCache(String videoId) {
    _audioCache.remove(videoId);
    _videoCache.remove(videoId);
  }

  void dispose() => _yt.close();
}
