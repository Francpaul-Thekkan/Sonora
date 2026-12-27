import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/apollo_models.dart';
import 'youtube_service.dart';

/// Persistent store for playlists, favorites, history, offline downloads, and settings.
class LibraryStore extends ChangeNotifier {
  static const _storageKey = 'sonora_library_v1';

  List<ApolloPlaylist> _playlists = [];
  List<TrackItem> _history = [];
  Map<String, dynamic> _offlineDownloads = {};
  Map<String, double> _activeDownloadProgress = {};
  Map<String, dynamic> _settings = {
    'high_quality_audio': true,
    'shuffle_mode': 'off',
    'video_mode_default': false,
    'username': 'Listener',
  };
  String? _offlineDir;

  List<ApolloPlaylist> get playlists => List.unmodifiable(_playlists);
  List<TrackItem> get history => List.unmodifiable(_history);
  Map<String, dynamic> get offlineDownloads =>
      Map.unmodifiable(_offlineDownloads);
  Map<String, dynamic> get settings => Map.unmodifiable(_settings);

  ApolloPlaylist get favoritesPlaylist {
    return _playlists.firstWhere(
      (p) => p.id == 'favorite' || p.source == 'favorite',
      orElse: () => ApolloPlaylist(
        id: 'favorite',
        name: 'Favorite',
        source: 'favorite',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        songs: const [],
      ),
    );
  }

  bool isFavorite(String trackId) =>
      favoritesPlaylist.songs.any((s) => s.id == trackId);

  bool isDownloaded(String trackId) {
    final entry = _offlineDownloads[trackId];
    if (entry is Map && entry['path'] is String) {
      return File(entry['path'] as String).existsSync();
    }
    return false;
  }

  double? downloadProgress(String trackId) => _activeDownloadProgress[trackId];

  String? getOfflineFilePath(String trackId) {
    final entry = _offlineDownloads[trackId];
    if (entry is Map && entry['path'] is String) {
      final path = entry['path'] as String;
      if (File(path).existsSync()) return path;
    }
    return null;
  }

  List<TrackItem> get downloadedTracks {
    final list = <TrackItem>[];
    for (final entry in _offlineDownloads.values) {
      if (entry is Map && entry['track'] is Map<String, dynamic>) {
        final track = TrackItem.fromJson(entry['track'] as Map<String, dynamic>);
        if (isDownloaded(track.id)) list.add(track);
      }
    }
    return list;
  }

  Future<void> load() async {
    final docs = await getApplicationDocumentsDirectory();
    _offlineDir = '${docs.path}/sonora_offline';

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      _playlists = [favoritesPlaylist];
      notifyListeners();
      return;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final backup = ApolloBackup.fromJson(decoded);
      _playlists =
          backup.playlists.isEmpty ? [favoritesPlaylist] : backup.playlists;
      _history = backup.history;
      _offlineDownloads = Map<String, dynamic>.from(backup.offlineDownloads);
      if (backup.settings.isNotEmpty) {
        _settings = Map<String, dynamic>.from(backup.settings);
      }
    } catch (_) {
      _playlists = [favoritesPlaylist];
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(toBackup().toJson()));
  }

  Future<void> restoreBackup(ApolloBackup backup) async {
    _playlists = List<ApolloPlaylist>.from(backup.playlists);
    if (!_playlists.any((p) => p.id == 'favorite' || p.source == 'favorite')) {
      _playlists.insert(0, favoritesPlaylist);
    }
    _history = List<TrackItem>.from(backup.history);
    if (backup.settings.isNotEmpty) {
      _settings = Map<String, dynamic>.from(backup.settings);
    }
    await _save();
    notifyListeners();
  }

  ApolloBackup toBackup() {
    return ApolloBackup(
      version: 1,
      createdAt: DateTime.now().toUtc().toIso8601String(),
      playlists: _playlists,
      history: _history,
      offlineDownloads: _offlineDownloads,
      settings: _settings,
    );
  }

  Future<void> downloadTrack(TrackItem track, YouTubeService yt) async {
    if (_activeDownloadProgress.containsKey(track.id)) return;
    final dir = _offlineDir ?? (await getApplicationDocumentsDirectory()).path;
    final target = File('$dir/${track.id}.m4a');
    _activeDownloadProgress = {..._activeDownloadProgress, track.id: 0.0};
    notifyListeners();

    try {
      final hq = _settings['high_quality_audio'] != false;
      await yt.downloadAudio(
        track.id,
        target,
        highQuality: hq,
        onProgress: (p) {
          _activeDownloadProgress = {..._activeDownloadProgress, track.id: p};
          notifyListeners();
        },
      );
      _offlineDownloads = {
        ..._offlineDownloads,
        track.id: {
          'path': target.path,
          'savedAtMs': DateTime.now().millisecondsSinceEpoch,
          'track': track.toPlaylistJson(),
        },
      };
      // Also mirror into an "Offline" playlist if present.
      final offIdx = _playlists
          .indexWhere((p) => p.id == 'offline' || p.name.toLowerCase() == 'offline');
      if (offIdx != -1 && !_playlists[offIdx].songs.any((s) => s.id == track.id)) {
        _playlists[offIdx] = _playlists[offIdx].copyWith(
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          songs: [track, ..._playlists[offIdx].songs],
        );
      }
      await _save();
    } finally {
      final next = Map<String, double>.from(_activeDownloadProgress);
      next.remove(track.id);
      _activeDownloadProgress = next;
      notifyListeners();
    }
  }

  Future<void> deleteDownload(String trackId) async {
    final path = getOfflineFilePath(trackId);
    if (path != null) {
      final f = File(path);
      if (await f.exists()) await f.delete();
    }
    final next = Map<String, dynamic>.from(_offlineDownloads);
    next.remove(trackId);
    _offlineDownloads = next;
    await _save();
    notifyListeners();
  }

  Future<void> toggleFavorite(TrackItem track) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final idx = _playlists
        .indexWhere((p) => p.id == 'favorite' || p.source == 'favorite');
    final fav = idx == -1 ? favoritesPlaylist : _playlists[idx];
    final exists = fav.songs.any((s) => s.id == track.id);
    final updatedSongs = exists
        ? fav.songs.where((s) => s.id != track.id).toList()
        : [track, ...fav.songs];
    final updatedFav = fav.copyWith(updatedAtMs: now, songs: updatedSongs);

    if (idx == -1) {
      _playlists.insert(0, updatedFav);
    } else {
      _playlists[idx] = updatedFav;
    }
    await _save();
    notifyListeners();
  }

  Future<void> recordPlay(TrackItem track) async {
    _history = [
      track,
      ..._history.where((t) => t.id != track.id),
    ].take(100).toList();
    await _save();
    notifyListeners();
  }

  Future<void> createPlaylist(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _playlists = [
      ..._playlists,
      ApolloPlaylist(
        id: 'pl_$now',
        name: trimmed,
        source: 'local',
        createdAtMs: now,
        updatedAtMs: now,
        songs: const [],
      ),
    ];
    await _save();
    notifyListeners();
  }

  Future<void> addToPlaylist(String playlistId, TrackItem track) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final pl = _playlists[idx];
    if (pl.songs.any((s) => s.id == track.id)) return;
    _playlists[idx] = pl.copyWith(
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      songs: [...pl.songs, track],
    );
    await _save();
    notifyListeners();
  }

  Future<void> removeFromPlaylist(String playlistId, String trackId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final pl = _playlists[idx];
    _playlists[idx] = pl.copyWith(
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      songs: pl.songs.where((s) => s.id != trackId).toList(),
    );
    await _save();
    notifyListeners();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists = _playlists.where((p) => p.id != playlistId).toList();
    await _save();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    _history = [];
    await _save();
    notifyListeners();
  }

  Future<void> updateSetting(String key, dynamic value) async {
    _settings = {..._settings, key: value};
    await _save();
    notifyListeners();
  }
}
