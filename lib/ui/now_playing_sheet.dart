import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/apollo_models.dart';
import '../services/library_store.dart';
import '../services/player_controller.dart';
import '../services/youtube_service.dart';
import 'artwork_view.dart';
import 'liquid_glass.dart';

class NowPlayingSheet extends StatelessWidget {
  final PlayerController player;
  final LibraryStore library;
  final YouTubeService youtube;

  const NowPlayingSheet({
    super.key,
    required this.player,
    required this.library,
    required this.youtube,
  });

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([player, library]),
      builder: (context, _) {
        final track = player.currentTrack;
        if (track == null) return const SizedBox.shrink();
        final isFav = library.isFavorite(track.id);
        final isDl = library.isDownloaded(track.id);
        final dlProg = library.downloadProgress(track.id);
        final maxMs = player.duration.inMilliseconds > 0
            ? player.duration.inMilliseconds.toDouble()
            : 1.0;
        final curMs = player.position.inMilliseconds
            .clamp(0, maxMs.toInt())
            .toDouble();
        final vc = player.videoController;

        return Material(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (track.highResArtwork.isNotEmpty)
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
                  child: Opacity(
                    opacity: 0.45,
                    child: ArtworkView(
                      url: track.highResArtwork,
                      size: MediaQuery.of(context).size.height,
                      radius: 0,
                    ),
                  ),
                ),
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x44000000), Color(0xF0000000)],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white38,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 14),
                      LiquidGlass(
                        borderRadius: 20,
                        padding: const EdgeInsets.all(4),
                        child: CupertinoSlidingSegmentedControl<bool>(
                          groupValue: player.videoMode,
                          backgroundColor: Colors.transparent,
                          thumbColor: const Color(0xFFFA243C),
                          children: const {
                            false: Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 6),
                              child: Text('Audio',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13)),
                            ),
                            true: Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 6),
                              child: Text('Video',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13)),
                            ),
                          },
                          onValueChanged: (v) {
                            if (v != null) player.setVideoMode(v);
                          },
                        ),
                      ),
                      const Spacer(),
                      if (player.videoMode && vc != null && vc.value.isInitialized)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: vc.value.aspectRatio,
                            child: VideoPlayer(vc),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 34,
                                offset: Offset(0, 18),
                              ),
                            ],
                          ),
                          child: ArtworkView(
                            url: track.highResArtwork,
                            size: MediaQuery.of(context).size.width - 64,
                            radius: 18,
                          ),
                        ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  track.displayArtist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: dlProg != null
                                ? SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      value: dlProg > 0 ? dlProg : null,
                                      strokeWidth: 2.2,
                                      color: const Color(0xFFFA243C),
                                    ),
                                  )
                                : Icon(
                                    isDl
                                        ? CupertinoIcons.arrow_down_circle_fill
                                        : CupertinoIcons.arrow_down_circle,
                                    color: isDl
                                        ? const Color(0xFFFA243C)
                                        : Colors.white70,
                                  ),
                            onPressed: () {
                              if (isDl) {
                                library.deleteDownload(track.id);
                              } else {
                                library.downloadTrack(track, youtube);
                              }
                            },
                          ),
                          IconButton(
                            icon: Icon(
                              isFav
                                  ? CupertinoIcons.heart_fill
                                  : CupertinoIcons.heart,
                              color: isFav
                                  ? const Color(0xFFFA243C)
                                  : Colors.white70,
                            ),
                            onPressed: () => library.toggleFavorite(track),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          activeTrackColor: Colors.white,
                          inactiveTrackColor: Colors.white24,
                          thumbColor: Colors.white,
                        ),
                        child: Slider(
                          value: curMs,
                          max: maxMs,
                          onChanged: (v) =>
                              player.seek(Duration(milliseconds: v.toInt())),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _fmt(player.position),
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 12),
                          ),
                          Text(
                            '-${_fmt(player.duration - player.position)}',
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            icon: Icon(
                              CupertinoIcons.shuffle,
                              color: player.shuffle
                                  ? const Color(0xFFFA243C)
                                  : Colors.white70,
                            ),
                            onPressed: player.toggleShuffle,
                          ),
                          IconButton(
                            icon: const Icon(
                              CupertinoIcons.backward_fill,
                              color: Colors.white,
                              size: 34,
                            ),
                            onPressed: player.previous,
                          ),
                          IconButton(
                            iconSize: 60,
                            icon: player.isLoading
                                ? const CupertinoActivityIndicator(
                                    color: Colors.white,
                                    radius: 16,
                                  )
                                : Icon(
                                    player.isPlaying
                                        ? CupertinoIcons.pause_circle_fill
                                        : CupertinoIcons.play_circle_fill,
                                    color: Colors.white,
                                  ),
                            onPressed: player.togglePlayPause,
                          ),
                          IconButton(
                            icon: const Icon(
                              CupertinoIcons.forward_fill,
                              color: Colors.white,
                              size: 34,
                            ),
                            onPressed: () => player.next(),
                          ),
                          IconButton(
                            icon: Icon(
                              player.repeat == RepeatMode.one
                                  ? CupertinoIcons.repeat_1
                                  : CupertinoIcons.repeat,
                              color: player.repeat == RepeatMode.off
                                  ? Colors.white70
                                  : const Color(0xFFFA243C),
                            ),
                            onPressed: player.cycleRepeat,
                          ),
                        ],
                      ),
                      if (player.errorMessage != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          player.errorMessage!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.redAccent, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(CupertinoIcons.text_badge_plus,
                                color: Colors.white70),
                            onPressed: () => _showAddToPlaylist(context, track),
                          ),
                          IconButton(
                            icon: const Icon(CupertinoIcons.list_bullet,
                                color: Colors.white70),
                            onPressed: () => _showQueue(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddToPlaylist(BuildContext context, TrackItem track) {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Add to Playlist'),
        actions: library.playlists
            .map(
              (pl) => CupertinoActionSheetAction(
                onPressed: () {
                  library.addToPlaylist(pl.id, track);
                  Navigator.pop(ctx);
                },
                child: Text(pl.name),
              ),
            )
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  void _showQueue(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      builder: (ctx) => SafeArea(
        child: ListView.builder(
          itemCount: player.queue.length,
          itemBuilder: (_, i) {
            final item = player.queue[i];
            final active = i == player.currentIndex;
            return ListTile(
              leading: ArtworkView(url: item.highResArtwork, size: 44),
              title: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? const Color(0xFFFA243C) : Colors.white,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              subtitle: Text(
                item.displayArtist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(ctx);
                player.playQueue(player.queue, startIndex: i);
              },
            );
          },
        ),
      ),
    );
  }
}
