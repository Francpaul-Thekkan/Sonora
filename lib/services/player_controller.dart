import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import '../models/apollo_models.dart';
import 'library_store.dart';
import 'youtube_service.dart';

enum RepeatMode { off, all, one }

/// Coordinates offline/online Audio (`just_audio` + `audio_service`) and Video (`video_player`).
class PlayerController extends ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  VideoPlayerController? _videoController;
  final YouTubeService _yt;
  final LibraryStore _library;
  AudioHandler? _handler;

  List<TrackItem> _queue = [];
  int _currentIndex = -1;
  bool _isLoading = false;
  bool _shuffle = false;
  bool _videoMode = false;
  RepeatMode _repeat = RepeatMode.off;
  String? _errorMessage;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;

  PlayerController(this._yt, this._library) {
    _bindAudioStreams();
  }

  TrackItem? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;
  List<TrackItem> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  bool get isLoading => _isLoading;
  bool get isPlaying => _isPlaying;
  bool get shuffle => _shuffle;
  bool get videoMode => _videoMode;
  VideoPlayerController? get videoController => _videoController;
  RepeatMode get repeat => _repeat;
  String? get errorMessage => _errorMessage;
  Duration get position => _position;
  Duration get duration => _duration;

  Future<void> init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    _handler = await AudioService.init(
      builder: () => _SonoraAudioHandler(this),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.sonora.audio',
        androidNotificationChannelName: 'Sonora Audio',
      ),
    );
  }

  void _bindAudioStreams() {
    _audioPlayer.positionStream.listen((pos) {
      if (_videoMode) return;
      _position = pos;
      notifyListeners();
    });
    _audioPlayer.durationStream.listen((dur) {
      if (_videoMode) return;
      _duration = dur ?? Duration.zero;
      notifyListeners();
    });
    _audioPlayer.playerStateStream.listen((state) {
      if (_videoMode) return;
      _isPlaying = state.playing;
      if (state.processingState == ProcessingState.completed) {
        unawaited(_handleTrackCompleted());
      }
      _syncHandlerState();
      notifyListeners();
    });
  }

  void _onVideoTick() {
    final vc = _videoController;
    if (vc == null || !_videoMode) return;
    final val = vc.value;
    _position = val.position;
    _duration = val.duration;
    _isPlaying = val.isPlaying;
    if (val.isInitialized &&
        val.duration > Duration.zero &&
        val.position >= val.duration &&
        !val.isPlaying) {
      unawaited(_handleTrackCompleted());
    }
    notifyListeners();
  }

  Future<void> _disposeVideo() async {
    final vc = _videoController;
    if (vc != null) {
      vc.removeListener(_onVideoTick);
      await vc.pause();
      await vc.dispose();
      _videoController = null;
    }
  }

  Future<void> _handleTrackCompleted() async {
    if (_repeat == RepeatMode.one && currentTrack != null) {
      await seek(Duration.zero);
      await play();
      return;
    }
    await next(autoAdvance: true);
  }

  Future<void> playQueue(List<TrackItem> tracks, {int startIndex = 0}) async {
    if (tracks.isEmpty) return;
    _queue = List<TrackItem>.from(tracks);
    _currentIndex = startIndex.clamp(0, _queue.length - 1);
    await _loadAndPlayCurrent();
  }

  Future<void> playTrack(TrackItem track) async {
    await playQueue([track], startIndex: 0);
  }

  Future<void> setVideoMode(bool enabled) async {
    if (_videoMode == enabled) return;
    final resumePos = _position;
    _videoMode = enabled;
    await _loadAndPlayCurrent(seekTo: resumePos);
  }

  Future<void> _loadAndPlayCurrent({Duration? seekTo}) async {
    final track = currentTrack;
    if (track == null) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final hq = _library.settings['high_quality_audio'] != false;
      if (_videoMode) {
        await _audioPlayer.pause();
        await _disposeVideo();
        final uri = await _yt.resolveMuxedVideoUri(track.id, highQuality: hq);
        final vc = VideoPlayerController.networkUrl(uri);
        await vc.initialize();
        if (seekTo != null && seekTo > Duration.zero) {
          await vc.seekTo(seekTo);
        }
        vc.addListener(_onVideoTick);
        _videoController = vc;
        await vc.play();
      } else {
        await _disposeVideo();
        final offlinePath = _library.getOfflineFilePath(track.id);
        if (offlinePath != null) {
          await _audioPlayer.setAudioSource(AudioSource.file(offlinePath));
        } else {
          Uri uri = await _yt.resolveAudioUri(track.id, highQuality: hq);
          try {
            await _audioPlayer.setAudioSource(AudioSource.uri(uri));
          } catch (_) {
            _yt.invalidateCache(track.id);
            uri = await _yt.resolveAudioUri(track.id, highQuality: hq);
            await _audioPlayer.setAudioSource(AudioSource.uri(uri));
          }
        }
        if (seekTo != null && seekTo > Duration.zero) {
          await _audioPlayer.seek(seekTo);
        }
        _updateMediaItem(track);
        await _audioPlayer.play();
      }
      await _library.recordPlay(track);
    } catch (e) {
      _errorMessage = 'Could not play "${track.title}": $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _updateMediaItem(TrackItem track) {
    final handler = _handler;
    if (handler is _SonoraAudioHandler) {
      handler.mediaItem.add(MediaItem(
        id: track.id,
        title: track.title,
        artist: track.displayArtist,
        artUri: track.highResArtwork.isNotEmpty
            ? Uri.tryParse(track.highResArtwork)
            : null,
        duration: _duration == Duration.zero ? null : _duration,
      ));
    }
  }

  void _syncHandlerState() {
    final handler = _handler;
    if (handler is _SonoraAudioHandler) {
      handler.playbackState.add(PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          _isPlaying ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek},
        playing: _isPlaying,
        processingState: _isLoading
            ? AudioProcessingState.loading
            : AudioProcessingState.ready,
        updatePosition: _position,
      ));
    }
  }

  Future<void> play() async {
    if (_videoMode) {
      await _videoController?.play();
    } else {
      await _audioPlayer.play();
    }
  }

  Future<void> pause() async {
    if (_videoMode) {
      await _videoController?.pause();
    } else {
      await _audioPlayer.pause();
    }
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> seek(Duration target) async {
    if (_videoMode) {
      await _videoController?.seekTo(target);
    } else {
      await _audioPlayer.seek(target);
    }
  }

  Future<void> next({bool autoAdvance = false}) async {
    if (_queue.isEmpty) return;
    if (_shuffle && _queue.length > 1) {
      final rng = Random();
      int nextIdx = _currentIndex;
      while (nextIdx == _currentIndex) {
        nextIdx = rng.nextInt(_queue.length);
      }
      _currentIndex = nextIdx;
      await _loadAndPlayCurrent();
      return;
    }

    if (_currentIndex + 1 < _queue.length) {
      _currentIndex++;
      await _loadAndPlayCurrent();
    } else if (_repeat == RepeatMode.all || !autoAdvance) {
      _currentIndex = 0;
      await _loadAndPlayCurrent();
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    if (_currentIndex > 0) {
      _currentIndex--;
    } else {
      _currentIndex = _queue.length - 1;
    }
    await _loadAndPlayCurrent();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeat() {
    _repeat = RepeatMode.values[(_repeat.index + 1) % RepeatMode.values.length];
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_disposeVideo());
    _audioPlayer.dispose();
    super.dispose();
  }
}

class _SonoraAudioHandler extends BaseAudioHandler {
  final PlayerController _controller;
  _SonoraAudioHandler(this._controller);

  @override
  Future<void> play() => _controller.play();

  @override
  Future<void> pause() => _controller.pause();

  @override
  Future<void> seek(Duration position) => _controller.seek(position);

  @override
  Future<void> skipToNext() => _controller.next();

  @override
  Future<void> skipToPrevious() => _controller.previous();
}
