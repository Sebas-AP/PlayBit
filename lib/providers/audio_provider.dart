import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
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
  final String? selectedFolderPath;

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
    this.selectedFolderPath,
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
    String? selectedFolderPath,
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
      selectedFolderPath: selectedFolderPath ?? this.selectedFolderPath,
    );
  }
}

class AudioNotifier extends StateNotifier<AudioState> {
  final AudioPlayer _player = AudioPlayer();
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
    _loadSelectedFolder();
    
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

    // 3. Keep any existing scanned songs (both device scanned and folder scanned)
    for (var song in state.localSongs) {
      if ((song.id.startsWith('scanned_') || song.id.startsWith('folder_')) && uniqueIds.add(song.id)) {
        combined.add(song);
      }
    }

    state = state.copyWith(localSongs: combined);
  }

  Future<void> _loadSelectedFolder() async {
    final prefs = await SharedPreferences.getInstance();
    final folderPath = prefs.getString('selected_folder_path');
    if (folderPath != null) {
      state = state.copyWith(selectedFolderPath: folderPath);
      // Automatically scan the folder if we have it saved!
      _scanFolder(folderPath);
    }
  }

  Future<void> selectFolder() async {
    try {
      final String? selectedDirectory = await FilePicker.getDirectoryPath();
      if (selectedDirectory == null) {
        return;
      }

      state = state.copyWith(selectedFolderPath: selectedDirectory);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_folder_path', selectedDirectory);

      await _scanFolder(selectedDirectory);
    } catch (e) {
      debugPrint('Error selecting folder: $e');
    }
  }

  Future<void> _scanFolder(String path) async {
    if (state.isScanning) return;
    state = state.copyWith(isScanning: true);

    try {
      final dir = Directory(path);
      if (!await dir.exists()) {
        state = state.copyWith(isScanning: false);
        return;
      }

      bool permissionGranted = false;
      if (Platform.isAndroid) {
        if (await Permission.audio.request().isGranted ||
            await Permission.storage.request().isGranted) {
          permissionGranted = true;
        }
      } else if (Platform.isIOS) {
        if (await Permission.storage.request().isGranted) {
          permissionGranted = true;
        }
      } else {
        permissionGranted = true;
      }

      if (!permissionGranted) {
        state = state.copyWith(isScanning: false);
        return;
      }

      final List<SongModel> scannedSongs = [];
      final audioExtensions = {'.mp3', '.m4a', '.wav', '.ogg', '.flac', '.aac'};

      // Helper function to recursively scan directories safely
      Future<void> scanDir(Directory directory) async {
        try {
          await for (final entity in directory.list(recursive: false, followLinks: false)) {
            if (entity is File) {
              final filePath = entity.path;
              final dotIdx = filePath.lastIndexOf('.');
              if (dotIdx != -1) {
                final ext = filePath.substring(dotIdx).toLowerCase();
                if (audioExtensions.contains(ext)) {
                  final fileName = filePath.split(Platform.pathSeparator).last;
                  final title = fileName.substring(0, fileName.lastIndexOf('.'));
                  final songId = 'folder_${filePath.hashCode}';

                  scannedSongs.add(SongModel(
                    id: songId,
                    title: title,
                    artist: 'Local Folder',
                    album: directory.path.split(Platform.pathSeparator).last,
                    url: filePath,
                    isLocal: true,
                    durationMs: 0,
                    albumArtUrl: null,
                    lyrics: 'Local file: $filePath',
                  ));
                }
              }
            } else if (entity is Directory) {
              await scanDir(entity);
            }
          }
        } catch (e) {
          debugPrint('Error listing directory ${directory.path}: $e');
        }
      }

      await scanDir(dir);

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
      debugPrint('Error scanning folder: $e');
      state = state.copyWith(isScanning: false);
    }
  }

  Future<void> scanLocalSongs() async {
    if (state.selectedFolderPath != null) {
      await _scanFolder(state.selectedFolderPath!);
    } else {
      await selectFolder();
    }
  }

  Future<String?> _resolveArchiveUrl(String id) async {
    final identifier = id.replaceFirst('archive_', '');
    try {
      final response = await http.get(Uri.parse('https://archive.org/metadata/$identifier/files'));
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic>? files = data['result'];
        if (files != null && files.isNotEmpty) {
          // Find first mp3 file
          final mp3File = files.firstWhere(
            (f) => f['name'].toString().toLowerCase().endsWith('.mp3'),
            orElse: () => null,
          );
          if (mp3File != null) {
            final fileName = Uri.encodeComponent(mp3File['name']);
            return 'https://archive.org/download/$identifier/$fileName';
          }
        }
      }
    } catch (e) {
      debugPrint('Error resolving Archive.org URL: $e');
    }
    return null;
  }

  Future<void> searchOnlineSongs(String query) async {
    if (query.trim().isEmpty) {
      state = state.copyWith(onlineSongs: kMockOnlineSongs);
      return;
    }

    try {
      final List<SongModel> results = [];
      
      // 1. Search YouTube and SoundCloud via Python backend
      try {
        final backendUrl = 'http://localhost:8080/search?q=${Uri.encodeComponent(query)}';
        final response = await http.get(Uri.parse(backendUrl));
        if (response.statusCode == 200) {
          final List<dynamic> data = json.decode(response.body);
          for (var item in data) {
            results.add(SongModel.fromJson(item as Map<String, dynamic>));
          }
        }
      } catch (e) {
        debugPrint('Error searching YouTube/SoundCloud backend: $e');
      }

      // 2. Search Archive.org
      try {
        final searchUrl = 'https://archive.org/advancedsearch.php?q=mediatype:audio+AND+format:MP3+AND+(title:${Uri.encodeComponent(query)}+OR+creator:${Uri.encodeComponent(query)})&fl[]=identifier,title,creator,album,downloads&sort[]=downloads+desc&rows=15&output=json';
        final response = await http.get(Uri.parse(searchUrl));
        if (response.statusCode == 200) {
          final Map<String, dynamic> data = json.decode(response.body);
          final docs = data['response']?['docs'] as List<dynamic>?;
          if (docs != null) {
            for (var doc in docs) {
              final id = doc['identifier'] as String?;
              if (id == null) continue;
              final title = doc['title'] as String? ?? 'Unknown Archive Audio';
              final creator = doc['creator'] as String? ?? 'Internet Archive';
              final album = doc['album'] as String? ?? 'Archive.org Collection';
              
              results.add(SongModel(
                id: 'archive_$id',
                title: title,
                artist: creator,
                album: album,
                url: 'archive://$id',
                isLocal: false,
                durationMs: 0,
                albumArtUrl: 'https://archive.org/services/img/$id',
                lyrics: 'Archive.org Item ID: $id',
              ));
            }
          }
        }
      } catch (e) {
        debugPrint('Error searching Archive.org: $e');
      }

      state = state.copyWith(onlineSongs: results);
    } catch (e) {
      debugPrint('Error searching online songs: $e');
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

      String songUrl = song.url;
      if (song.url.startsWith('archive://')) {
        final resolvedUrl = await _resolveArchiveUrl(song.id);
        if (resolvedUrl == null) {
          throw Exception('Could not resolve Archive.org MP3 file.');
        }
        songUrl = resolvedUrl;
      } else if (song.id.startsWith('youtube_') || song.id.startsWith('soundcloud_') ||
                 song.url.contains('youtube.com') || song.url.contains('youtu.be') ||
                 song.url.contains('soundcloud.com')) {
        // Stream audio using the local Python server redirection
        songUrl = 'http://localhost:8080/stream?url=${Uri.encodeComponent(song.url)}';
      }

      // Play audio with background capabilities (via MediaItem tag)
      final audioSource = AudioSource.uri(
        songUrl.startsWith('http') ? Uri.parse(songUrl) : Uri.file(songUrl),
        tag: MediaItem(
          id: song.id,
          album: song.album,
          title: song.title,
          artist: song.artist,
          artUri: song.albumArtUrl != null && song.albumArtUrl!.startsWith('http')
              ? Uri.parse(song.albumArtUrl!)
              : null,
        ),
      );

      await _player.setAudioSource(audioSource);
      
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
