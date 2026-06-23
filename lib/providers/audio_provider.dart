import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart' as aq;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/song_model.dart';
import '../constants/mock_songs.dart';
import 'download_provider.dart';

class AudioState {
  final SongModel? currentSong;
  final bool isPlaying;
  final List<SongModel> queue;
  final int currentIndex;
  final Duration position;
  final Duration duration;
  final bool isShuffle;
  final bool isRepeat;
  final List<SongModel> localSongs; // Scanned + Mock + Downloads
  final List<SongModel> onlineSongs; // Mock online
  final Map<String, int> playCounts;
  final bool isScanning;

  AudioState({
    this.currentSong,
    required this.isPlaying,
    required this.queue,
    required this.currentIndex,
    required this.position,
    required this.duration,
    required this.isShuffle,
    required this.isRepeat,
    required this.localSongs,
    required this.onlineSongs,
    required this.playCounts,
    required this.isScanning,
  });

  AudioState copyWith({
    SongModel? currentSong,
    bool? isPlaying,
    List<SongModel>? queue,
    int? currentIndex,
    Duration? position,
    Duration? duration,
    bool? isShuffle,
    bool? isRepeat,
    List<SongModel>? localSongs,
    List<SongModel>? onlineSongs,
    Map<String, int>? playCounts,
    bool? isScanning,
  }) {
    return AudioState(
      currentSong: currentSong ?? this.currentSong,
      isPlaying: isPlaying ?? this.isPlaying,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isShuffle: isShuffle ?? this.isShuffle,
      isRepeat: isRepeat ?? this.isRepeat,
      localSongs: localSongs ?? this.localSongs,
      onlineSongs: onlineSongs ?? this.onlineSongs,
      playCounts: playCounts ?? this.playCounts,
      isScanning: isScanning ?? this.isScanning,
    );
  }
}

class AudioNotifier extends StateNotifier<AudioState> {
  final AudioPlayer _player = AudioPlayer();
  final aq.OnAudioQuery _audioQuery = aq.OnAudioQuery();
  final Ref _ref;

  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  AudioNotifier(this._ref)
      : super(AudioState(
          isPlaying: false,
          queue: [],
          currentIndex: -1,
          position: Duration.zero,
          duration: Duration.zero,
          isShuffle: false,
          isRepeat: false,
          localSongs: kMockLocalSongs,
          onlineSongs: kMockOnlineSongs,
          playCounts: {},
          isScanning: false,
        )) {
    _initStreams();
    _loadPlayCounts();
    _syncDownloadedSongs();
    
    // Listen to download changes to add them to localSongs
    _ref.listen(downloadProvider, (previous, nextState) {
      _syncDownloadedSongs();
    });
  }

  void _initStreams() {
    _positionSubscription = _player.positionStream.listen((pos) {
      state = state.copyWith(position: pos);
    });

    _durationSubscription = _player.durationStream.listen((dur) {
      if (dur != null) {
        state = state.copyWith(duration: dur);
      }
    });

    _playerStateSubscription = _player.playerStateStream.listen((playerState) {
      final isPlaying = playerState.playing;
      final processingState = playerState.processingState;

      state = state.copyWith(isPlaying: isPlaying);

      if (processingState == ProcessingState.completed) {
        next();
      }
    });
  }

  Future<void> _loadPlayCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final countsJson = prefs.getString('play_counts') ?? '{}';
    try {
      final decoded = Map<String, int>.from(json.decode(countsJson) as Map);
      state = state.copyWith(playCounts: decoded);
    } catch (_) {}
  }

  Future<void> _incrementPlayCount(String songId) async {
    final updated = Map<String, int>.from(state.playCounts);
    updated[songId] = (updated[songId] ?? 0) + 1;
    state = state.copyWith(playCounts: updated);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('play_counts', json.encode(updated));
  }

  void _syncDownloadedSongs() {
    final downloads = _ref.read(downloadProvider).downloadedSongs;
    
    // Combine scanned local songs + mock local songs + downloaded songs
    final uniqueIds = <String>{};
    final combined = <SongModel>[];

    // 1. Add downloaded songs
    for (var song in downloads) {
      if (uniqueIds.add(song.id)) {
        combined.add(song);
      }
    }

    // 2. Add mock local songs
    for (var song in kMockLocalSongs) {
      if (uniqueIds.add(song.id)) {
        combined.add(song);
      }
    }

    // 3. Keep any existing scanned songs
    for (var song in state.localSongs) {
      if (song.id.startsWith('scanned_') && uniqueIds.add(song.id)) {
        combined.add(song);
      }
    }

    state = state.copyWith(localSongs: combined);
  }

  Future<void> scanLocalSongs() async {
    if (state.isScanning) return;
    state = state.copyWith(isScanning: true);

    try {
      if (kIsWeb || !Platform.isAndroid && !Platform.isIOS) {
        // Fallback for non-mobile platforms
        state = state.copyWith(isScanning: false);
        return;
      }

      // Check permission
      bool permissionGranted = false;
      if (Platform.isAndroid) {
        // On Android 13+ (API 33), request audio permission. Otherwise storage.
        if (await Permission.audio.request().isGranted) {
          permissionGranted = true;
        } else if (await Permission.storage.request().isGranted) {
          permissionGranted = true;
        }
      } else if (Platform.isIOS) {
        if (await Permission.storage.request().isGranted) {
          permissionGranted = true;
        }
      }

      if (!permissionGranted) {
        state = state.copyWith(isScanning: false);
        return;
      }

      // Query songs
      final songs = await _audioQuery.querySongs(
        sortType: null,
        orderType: aq.OrderType.ASC_OR_SMALLER,
        uriType: aq.UriType.EXTERNAL,
        ignoreCase: true,
      );

      final scannedSongs = songs
          .where((song) => song.isMusic == true && song.duration != null && song.duration! > 5000)
          .map((song) => SongModel(
                id: 'scanned_${song.id}',
                title: song.title,
                artist: song.artist ?? 'Unknown Artist',
                album: song.album ?? 'Unknown Album',
                url: song.uri ?? '',
                isLocal: true,
                durationMs: song.duration ?? 0,
                albumArtUrl: null,
                lyrics: 'Local song loaded from device.',
              ))
          .toList();

      // Merge with mock + downloads
      final downloads = _ref.read(downloadProvider).downloadedSongs;
      final uniqueIds = <String>{};
      final combined = <SongModel>[];

      for (var s in downloads) {
        if (uniqueIds.add(s.id)) combined.add(s);
      }
      for (var s in kMockLocalSongs) {
        if (uniqueIds.add(s.id)) combined.add(s);
      }
      for (var s in scannedSongs) {
        if (uniqueIds.add(s.id)) combined.add(s);
      }

      state = state.copyWith(localSongs: combined, isScanning: false);
    } catch (e) {
      debugPrint('Error scanning songs: $e');
      state = state.copyWith(isScanning: false);
    }
  }

  Future<void> play(SongModel song, List<SongModel> queue) async {
    try {
      final index = queue.indexWhere((s) => s.id == song.id);
      
      state = state.copyWith(
        currentSong: song,
        queue: queue,
        currentIndex: index,
        position: Duration.zero,
        duration: Duration.zero,
      );

      // Play audio
      if (song.url.startsWith('http')) {
        await _player.setUrl(song.url);
      } else {
        await _player.setFilePath(song.url);
      }
      
      _player.play();
      _incrementPlayCount(song.id);
    } catch (e) {
      debugPrint('Error playing song: $e');
      // If error occurs (e.g. file not found), try next track
      next();
    }
  }

  void pause() {
    _player.pause();
  }

  void resume() {
    _player.play();
  }

  void stop() {
    _player.stop();
    state = state.copyWith(
      currentSong: null,
      currentIndex: -1,
      isPlaying: false,
      position: Duration.zero,
      duration: Duration.zero,
    );
  }

  void seek(Duration pos) {
    _player.seek(pos);
  }

  void next() {
    if (state.queue.isEmpty) return;

    if (state.isRepeat) {
      // Loop current song
      if (state.currentSong != null) {
        play(state.currentSong!, state.queue);
      }
      return;
    }

    int nextIndex = state.currentIndex + 1;
    if (nextIndex >= state.queue.length) {
      nextIndex = 0; // Wrap around to the start
    }

    if (state.isShuffle) {
      nextIndex = Random().nextInt(state.queue.length);
    }

    if (nextIndex >= 0 && nextIndex < state.queue.length) {
      play(state.queue[nextIndex], state.queue);
    }
  }

  void previous() {
    if (state.queue.isEmpty) return;

    int prevIndex = state.currentIndex - 1;
    if (prevIndex < 0) {
      prevIndex = state.queue.length - 1; // Wrap around to the end
    }

    if (state.isShuffle) {
      prevIndex = Random().nextInt(state.queue.length);
    }

    if (prevIndex >= 0 && prevIndex < state.queue.length) {
      play(state.queue[prevIndex], state.queue);
    }
  }

  void toggleShuffle() {
    state = state.copyWith(isShuffle: !state.isShuffle);
  }

  void toggleRepeat() {
    state = state.copyWith(isRepeat: !state.isRepeat);
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }
}

final audioProvider = StateNotifierProvider<AudioNotifier, AudioState>((ref) {
  return AudioNotifier(ref);
});
