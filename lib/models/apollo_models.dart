/// Models matching Apollo Music's `backup.json` schema (version 1).
class TrackItem {
  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String type;

  const TrackItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    this.type = 'song',
  });

  /// Parses both playlist entries (`imageUrl`) and history entries (`image`).
  factory TrackItem.fromJson(Map<String, dynamic> json) {
    return TrackItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Unknown Title').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? json['image'] ?? '').toString(),
      type: (json['type'] ?? 'song').toString(),
    );
  }

  Map<String, dynamic> toPlaylistJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'imageUrl': imageUrl,
        'type': type,
      };

  Map<String, dynamic> toHistoryJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'image': imageUrl,
        'type': type,
      };

  /// Extracts a clean artist/subtitle line from Apollo's combined subtitle string.
  String get displayArtist {
    final cleaned = subtitle
        .replaceFirst(RegExp(r'^Song\s*•\s*'), '')
        .split('•')
        .first
        .trim();
    return cleaned.isEmpty ? 'YouTube Music' : cleaned;
  }

  /// Requests a higher-resolution thumbnail when Google/YouTube CDN sizes are small.
  String get highResArtwork {
    if (imageUrl.contains('=w120-h120')) {
      return imageUrl.replaceAll('=w120-h120', '=w544-h544');
    }
    if (imageUrl.isEmpty && id.isNotEmpty) {
      return 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
    }
    return imageUrl;
  }
}

class ApolloPlaylist {
  final String id;
  final String name;
  final String source;
  final int createdAtMs;
  final int updatedAtMs;
  final List<TrackItem> songs;

  const ApolloPlaylist({
    required this.id,
    required this.name,
    required this.source,
    required this.createdAtMs,
    required this.updatedAtMs,
    required this.songs,
  });

  factory ApolloPlaylist.fromJson(Map<String, dynamic> json) {
    final rawSongs = (json['songs'] as List<dynamic>? ?? []);
    return ApolloPlaylist(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Playlist').toString(),
      source: (json['source'] ?? 'local').toString(),
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
      songs: rawSongs
          .whereType<Map<String, dynamic>>()
          .map(TrackItem.fromJson)
          .where((t) => t.id.isNotEmpty)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'source': source,
        'createdAtMs': createdAtMs,
        'updatedAtMs': updatedAtMs,
        'songs': songs.map((s) => s.toPlaylistJson()).toList(),
      };

  ApolloPlaylist copyWith({
    String? name,
    int? updatedAtMs,
    List<TrackItem>? songs,
  }) {
    return ApolloPlaylist(
      id: id,
      name: name ?? this.name,
      source: source,
      createdAtMs: createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      songs: songs ?? this.songs,
    );
  }
}

class ApolloBackup {
  final int version;
  final String createdAt;
  final List<ApolloPlaylist> playlists;
  final List<TrackItem> history;
  final List<dynamic> deviceSongs;
  final Map<String, dynamic> offlineDownloads;
  final Map<String, dynamic> settings;

  const ApolloBackup({
    this.version = 1,
    required this.createdAt,
    required this.playlists,
    required this.history,
    this.deviceSongs = const [],
    this.offlineDownloads = const {},
    this.settings = const {},
  });

  factory ApolloBackup.fromJson(Map<String, dynamic> json) {
    final rawPlaylists = (json['playlists'] as List<dynamic>? ?? []);
    final rawHistory = (json['history'] as List<dynamic>? ?? []);
    return ApolloBackup(
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdAt: (json['createdAt'] ?? DateTime.now().toUtc().toIso8601String())
          .toString(),
      playlists: rawPlaylists
          .whereType<Map<String, dynamic>>()
          .map(ApolloPlaylist.fromJson)
          .toList(),
      history: rawHistory
          .whereType<Map<String, dynamic>>()
          .map(TrackItem.fromJson)
          .where((t) => t.id.isNotEmpty)
          .toList(),
      deviceSongs: (json['deviceSongs'] as List<dynamic>? ?? []),
      offlineDownloads:
          Map<String, dynamic>.from(json['offlineDownloads'] as Map? ?? {}),
      settings: Map<String, dynamic>.from(json['settings'] as Map? ?? {}),
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'createdAt': createdAt,
        'playlists': playlists.map((p) => p.toJson()).toList(),
        'history': history.map((h) => h.toHistoryJson()).toList(),
        'deviceSongs': deviceSongs,
        'offlineDownloads': offlineDownloads,
        'settings': settings,
      };
}
