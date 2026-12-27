import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/apollo_models.dart';
import '../services/backup_service.dart';
import '../services/library_store.dart';
import '../services/player_controller.dart';
import '../services/youtube_service.dart';
import 'artwork_view.dart';
import 'liquid_glass.dart';
import 'mini_player.dart';

const _appleRed = Color(0xFFFA243C);

class HomeShell extends StatefulWidget {
  final LibraryStore library;
  final PlayerController player;
  final YouTubeService youtube;

  const HomeShell({
    super.key,
    required this.library,
    required this.player,
    required this.youtube,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.library, widget.player]),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              IndexedStack(
                index: _tab,
                children: [
                  _HomeTab(
                    library: widget.library,
                    player: widget.player,
                    youtube: widget.youtube,
                  ),
                  _LibraryTab(
                    library: widget.library,
                    player: widget.player,
                    youtube: widget.youtube,
                  ),
                  _SearchTab(
                    library: widget.library,
                    player: widget.player,
                    youtube: widget.youtube,
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MiniPlayer(
                        player: widget.player,
                        library: widget.library,
                        youtube: widget.youtube,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: LiquidGlass(
                          borderRadius: 28,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _NavPillItem(
                                icon: CupertinoIcons.home,
                                label: 'Home',
                                active: _tab == 0,
                                onTap: () => setState(() => _tab = 0),
                              ),
                              _NavPillItem(
                                icon: CupertinoIcons.music_albums_fill,
                                label: 'Library',
                                active: _tab == 1,
                                onTap: () => setState(() => _tab = 1),
                              ),
                              _NavPillItem(
                                icon: CupertinoIcons.search,
                                label: 'Search',
                                active: _tab == 2,
                                onTap: () => setState(() => _tab = 2),
                              ),
                            ],
                          ),
                        ),
                      ),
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
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? _appleRed : Colors.white70;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final LibraryStore library;
  final PlayerController player;
  final YouTubeService youtube;

  const _HomeTab({
    required this.library,
    required this.player,
    required this.youtube,
  });

  @override
  Widget build(BuildContext context) {
    final recent = library.history;
    final favs = library.favoritesPlaylist.songs;
    final offline = library.downloadedTracks;

    return CustomScrollView(
      slivers: [
        const CupertinoSliverNavigationBar(
          largeTitle: Text('Sonora', style: TextStyle(color: Colors.white)),
          backgroundColor: Color(0xCC000000),
        ),
        if (offline.isNotEmpty) ...[
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Downloaded for Offline',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _HorizontalArtworkRow(
              tracks: offline,
              onTap: (i) => player.playQueue(offline, startIndex: i),
            ),
          ),
        ],
        if (favs.isNotEmpty) ...[
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 18, 16, 10),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Favorites',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _HorizontalArtworkRow(
              tracks: favs.take(15).toList(),
              onTap: (i) => player.playQueue(favs, startIndex: i),
            ),
          ),
        ],
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Text(
              'Recently Played',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (recent.isEmpty)
          const SliverPadding(
            padding: EdgeInsets.all(24),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Restore your Apollo backup in Library or search for any song to start listening.',
                style: TextStyle(color: Colors.white54, fontSize: 14),
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => _TrackRow(
                track: recent[i],
                library: library,
                youtube: youtube,
                onTap: () => player.playQueue(recent, startIndex: i),
              ),
              childCount: recent.length,
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 170)),
      ],
    );
  }
}

class _HorizontalArtworkRow extends StatelessWidget {
  final List<TrackItem> tracks;
  final void Function(int index) onTap;

  const _HorizontalArtworkRow({required this.tracks, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 192,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: tracks.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) {
          final track = tracks[i];
          return GestureDetector(
            onTap: () => onTap(i),
            child: SizedBox(
              width: 140,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ArtworkView(
                      url: track.highResArtwork, size: 140, radius: 12),
                  const SizedBox(height: 6),
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                  Text(
                    track.displayArtist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LibraryTab extends StatelessWidget {
  final LibraryStore library;
  final PlayerController player;
  final YouTubeService youtube;

  const _LibraryTab({
    required this.library,
    required this.player,
    required this.youtube,
  });

  Future<void> _importBackup(BuildContext context) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip', 'json'],
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    final file = res.files.first;
    final bytes = file.bytes;
    if (bytes == null) return;
    try {
      final isZip = file.name.toLowerCase().endsWith('.zip');
      final backup = BackupService.parseBytes(bytes, isZip: isZip);
      await library.restoreBackup(backup);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Restored ${backup.playlists.length} playlists and ${backup.history.length} history items.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup restore failed: $e')),
        );
      }
    }
  }

  Future<void> _exportBackup() async {
    final file = await BackupService.exportZip(library.toBackup());
    await Share.shareXFiles([XFile(file.path)], text: 'Sonora / Apollo Backup');
  }

  Future<void> _createPlaylist(BuildContext context) async {
    final ctrl = TextEditingController();
    await showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('New Playlist'),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: CupertinoTextField(
            controller: ctrl,
            placeholder: 'Playlist name',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              library.createPlaylist(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playlists = library.playlists;
    final offlineSongs = library.downloadedTracks;

    return CustomScrollView(
      slivers: [
        CupertinoSliverNavigationBar(
          largeTitle:
              const Text('Library', style: TextStyle(color: Colors.white)),
          backgroundColor: const Color(0xCC000000),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => _createPlaylist(context),
                child: const Icon(CupertinoIcons.add, color: _appleRed),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) =>
                        _SettingsPage(library: library, player: player),
                  ),
                ),
                child: const Icon(CupertinoIcons.gear, color: _appleRed),
              ),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    color: _appleRed,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    onPressed: () => _importBackup(context),
                    child: const Text('Restore Backup',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CupertinoButton(
                    color: const Color(0xFF1C1C1E),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    onPressed: _exportBackup,
                    child: const Text('Export .zip',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: ListTile(
            leading: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(CupertinoIcons.arrow_down_circle_fill,
                  color: _appleRed),
            ),
            title: const Text('Downloaded Songs',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
            subtitle: Text('${offlineSongs.length} offline tracks',
                style: const TextStyle(color: Colors.white54)),
            trailing: const Icon(CupertinoIcons.chevron_forward,
                color: Colors.white38, size: 18),
            onTap: () => Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => _PlaylistDetailPage(
                  title: 'Downloaded Songs',
                  songs: offlineSongs,
                  player: player,
                  library: library,
                  youtube: youtube,
                ),
              ),
            ),
          ),
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, i) {
              final pl = playlists[i];
              return ListTile(
                leading: ArtworkView(
                  url: pl.songs.isNotEmpty ? pl.songs.first.highResArtwork : '',
                  size: 52,
                  radius: 10,
                ),
                title: Text(pl.name,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: Text('${pl.songs.length} songs',
                    style: const TextStyle(color: Colors.white54)),
                trailing: const Icon(CupertinoIcons.chevron_forward,
                    color: Colors.white38, size: 18),
                onTap: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) => _PlaylistDetailPage(
                      title: pl.name,
                      songs: pl.songs,
                      playlistId: pl.id,
                      player: player,
                      library: library,
                      youtube: youtube,
                    ),
                  ),
                ),
              );
            },
            childCount: playlists.length,
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 170)),
      ],
    );
  }
}

/// Playlist view with Apple Music Play/Shuffle buttons and A-Z alphabetical jump index.
class _PlaylistDetailPage extends StatefulWidget {
  final String title;
  final List<TrackItem> songs;
  final String? playlistId;
  final PlayerController player;
  final LibraryStore library;
  final YouTubeService youtube;

  const _PlaylistDetailPage({
    required this.title,
    required this.songs,
    this.playlistId,
    required this.player,
    required this.library,
    required this.youtube,
  });

  @override
  State<_PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<_PlaylistDetailPage> {
  final ScrollController _scroll = ScrollController();
  bool _sortAZ = false;

  List<TrackItem> get _displayed {
    if (!_sortAZ) return widget.songs;
    final copy = List<TrackItem>.from(widget.songs);
    copy.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return copy;
  }

  void _jumpToLetter(String letter, List<TrackItem> items) {
    final idx = items.indexWhere(
        (t) => t.title.trim().toUpperCase().startsWith(letter));
    if (idx != -1) {
      _scroll.animateTo(
        (idx * 68.0).clamp(0.0, _scroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _displayed;
    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: CupertinoNavigationBar(
        backgroundColor: Colors.black,
        middle: Text(widget.title, style: const TextStyle(color: Colors.white)),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => setState(() => _sortAZ = !_sortAZ),
          child: Text(
            _sortAZ ? 'Order' : 'A–Z',
            style: const TextStyle(color: _appleRed, fontSize: 15),
          ),
        ),
      ),
      body: Stack(
        children: [
          ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.only(bottom: 170, right: 20),
            itemCount: items.length + 1,
            itemBuilder: (_, i) {
              if (i == 0) {
                if (items.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: CupertinoButton(
                          color: const Color(0xFF1C1C1E),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          onPressed: () =>
                              widget.player.playQueue(items, startIndex: 0),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(CupertinoIcons.play_fill,
                                  color: _appleRed, size: 17),
                              SizedBox(width: 6),
                              Text('Play',
                                  style: TextStyle(
                                      color: _appleRed,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CupertinoButton(
                          color: const Color(0xFF1C1C1E),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          onPressed: () {
                            if (!widget.player.shuffle) {
                              widget.player.toggleShuffle();
                            }
                            widget.player.playQueue(items, startIndex: 0);
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(CupertinoIcons.shuffle,
                                  color: _appleRed, size: 17),
                              SizedBox(width: 6),
                              Text('Shuffle',
                                  style: TextStyle(
                                      color: _appleRed,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              final track = items[i - 1];
              return _TrackRow(
                track: track,
                library: widget.library,
                youtube: widget.youtube,
                onTap: () => widget.player.playQueue(items, startIndex: i - 1),
              );
            },
          ),
          if (_sortAZ && items.length > 8)
            Positioned(
              right: 2,
              top: 16,
              bottom: 160,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: letters
                    .split('')
                    .map(
                      (ch) => GestureDetector(
                        onTap: () => _jumpToLetter(ch, items),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            ch,
                            style: const TextStyle(
                              color: _appleRed,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchTab extends StatefulWidget {
  final LibraryStore library;
  final PlayerController player;
  final YouTubeService youtube;

  const _SearchTab({
    required this.library,
    required this.player,
    required this.youtube,
  });

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  final TextEditingController _ctrl = TextEditingController();
  List<TrackItem> _results = const [];
  bool _loading = false;
  String? _error;

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hits = await widget.youtube.search(q);
      setState(() => _results = hits);
    } catch (e) {
      setState(() => _error = 'Search failed: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              'Search',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CupertinoSearchTextField(
              controller: _ctrl,
              placeholder: 'Songs, Artists, Videos',
              style: const TextStyle(color: Colors.white),
              backgroundColor: const Color(0xFF1C1C1E),
              onSubmitted: _search,
            ),
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                  child: CupertinoActivityIndicator(color: Colors.white)),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!,
                  style: const TextStyle(color: Colors.redAccent)),
            )
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 170),
                itemCount: _results.length,
                itemBuilder: (_, i) => _TrackRow(
                  track: _results[i],
                  library: widget.library,
                  youtube: widget.youtube,
                  onTap: () =>
                      widget.player.playQueue(_results, startIndex: i),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  final TrackItem track;
  final LibraryStore library;
  final YouTubeService youtube;
  final VoidCallback onTap;

  const _TrackRow({
    required this.track,
    required this.library,
    required this.youtube,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFav = library.isFavorite(track.id);
    final isDl = library.isDownloaded(track.id);
    final dlProg = library.downloadProgress(track.id);

    return ListTile(
      onTap: onTap,
      leading: ArtworkView(url: track.highResArtwork, size: 50, radius: 8),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style:
            const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        track.displayArtist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white54, fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: dlProg != null
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      value: dlProg > 0 ? dlProg : null,
                      strokeWidth: 2,
                      color: _appleRed,
                    ),
                  )
                : Icon(
                    isDl
                        ? CupertinoIcons.arrow_down_circle_fill
                        : CupertinoIcons.arrow_down_circle,
                    color: isDl ? _appleRed : Colors.white54,
                    size: 20,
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
              isFav ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
              color: isFav ? _appleRed : Colors.white54,
              size: 20,
            ),
            onPressed: () => library.toggleFavorite(track),
          ),
        ],
      ),
    );
  }
}

class _SettingsPage extends StatelessWidget {
  final LibraryStore library;
  final PlayerController player;

  const _SettingsPage({required this.library, required this.player});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([library, player]),
      builder: (context, _) {
        final s = library.settings;
        final hq = s['high_quality_audio'] != false;
        final user = (s['username'] ?? 'Listener').toString();
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: const CupertinoNavigationBar(
            backgroundColor: Colors.black,
            middle: Text('Settings', style: TextStyle(color: Colors.white)),
          ),
          body: ListView(
            children: [
              ListTile(
                title: const Text('Profile',
                    style: TextStyle(color: Colors.white)),
                subtitle:
                    Text(user, style: const TextStyle(color: Colors.white54)),
              ),
              SwitchListTile(
                activeColor: _appleRed,
                title: const Text('High Quality Audio',
                    style: TextStyle(color: Colors.white)),
                subtitle: const Text('Prefer highest bitrate AAC/MP4 stream',
                    style: TextStyle(color: Colors.white54)),
                value: hq,
                onChanged: (v) =>
                    library.updateSetting('high_quality_audio', v),
              ),
              SwitchListTile(
                activeColor: _appleRed,
                title: const Text('Video Mode',
                    style: TextStyle(color: Colors.white)),
                subtitle: const Text('Play music video instead of audio-only',
                    style: TextStyle(color: Colors.white54)),
                value: player.videoMode,
                onChanged: (v) => player.setVideoMode(v),
              ),
              ListTile(
                title: const Text('Clear Listening History',
                    style: TextStyle(color: _appleRed)),
                onTap: () async {
                  await library.clearHistory();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('History cleared')),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
