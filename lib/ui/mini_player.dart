import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/library_store.dart';
import '../services/player_controller.dart';
import '../services/youtube_service.dart';
import 'artwork_view.dart';
import 'liquid_glass.dart';
import 'now_playing_sheet.dart';

class MiniPlayer extends StatelessWidget {
  final PlayerController player;
  final LibraryStore library;
  final YouTubeService youtube;

  const MiniPlayer({
    super.key,
    required this.player,
    required this.library,
    required this.youtube,
  });

  @override
  Widget build(BuildContext context) {
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: GestureDetector(
        onTap: () => showCupertinoModalPopup(
          context: context,
          builder: (_) => NowPlayingSheet(
            player: player,
            library: library,
            youtube: youtube,
          ),
        ),
        child: LiquidGlass(
          borderRadius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: SizedBox(
            height: 60,
            child: Row(
              children: [
                ArtworkView(url: track.highResArtwork, size: 42, radius: 8),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Row(
                        children: [
                          if (library.isDownloaded(track.id)) ...[
                            const Icon(
                              CupertinoIcons.arrow_down_circle_fill,
                              color: Color(0xFFFA243C),
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              track.displayArtist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (player.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: CupertinoActivityIndicator(color: Colors.white),
                  )
                else
                  IconButton(
                    icon: Icon(
                      player.isPlaying
                          ? CupertinoIcons.pause_fill
                          : CupertinoIcons.play_fill,
                      color: Colors.white,
                    ),
                    onPressed: player.togglePlayPause,
                  ),
                IconButton(
                  icon: const Icon(
                    CupertinoIcons.forward_fill,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () => player.next(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
