import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/song_model.dart';

enum DownloadStatus { idle, downloading, completed, failed }

class DownloadState {
  final List<SongModel> downloadedSongs;
  final Map<String, DownloadStatus> statuses;
  final Map<String, double> progress;

  DownloadState({
    required this.downloadedSongs,
    required this.statuses,
    required this.progress,
  });

  DownloadState copyWith({
    List<SongModel>? downloadedSongs,
    Map<String, DownloadStatus>? statuses,
    Map<String, double>? progress,
  }) {
    return DownloadState(
      downloadedSongs: downloadedSongs ?? this.downloadedSongs,
      statuses: statuses ?? this.statuses,
      progress: progress ?? this.progress,
    );
  }
}

class DownloadNotifier extends StateNotifier<DownloadState> {
  DownloadNotifier()
      : super(DownloadState(
          downloadedSongs: [],
          statuses: {},
          progress: {},
        )) {
    _loadDownloadedSongs();
  }

  Future<void> _loadDownloadedSongs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList('downloaded_songs') ?? [];
    final songs = jsonList
        .map((e) => SongModel.fromJson(json.decode(e) as Map<String, dynamic>))
        .toList();
    state = state.copyWith(downloadedSongs: songs);
  }

  Future<void> downloadSong(SongModel song) async {
    if (state.statuses[song.id] == DownloadStatus.downloading ||
        state.statuses[song.id] == DownloadStatus.completed) {
      return;
    }

    state = state.copyWith(
      statuses: {...state.statuses, song.id: DownloadStatus.downloading},
      progress: {...state.progress, song.id: 0.0},
    );

    try {
      String downloadUrl = song.url;
      if (song.url.startsWith('archive://')) {
        final identifier = song.id.replaceFirst('archive_', '');
        final response = await http.get(Uri.parse('https://archive.org/metadata/$identifier/files'));
        if (response.statusCode == 200) {
          final Map<String, dynamic> data = json.decode(response.body);
          final List<dynamic>? files = data['result'];
          if (files != null && files.isNotEmpty) {
            final mp3File = files.firstWhere(
              (f) => f['name'].toString().toLowerCase().endsWith('.mp3'),
              orElse: () => null,
            );
            if (mp3File != null) {
              final fileName = Uri.encodeComponent(mp3File['name']);
              downloadUrl = 'https://archive.org/download/$identifier/$fileName';
            } else {
              throw Exception('No MP3 file found in Archive item.');
            }
          } else {
            throw Exception('No files in Archive item.');
          }
        } else {
          throw Exception('Failed to fetch Archive files metadata.');
        }
      } else if (song.id.startsWith('youtube_') || song.id.startsWith('soundcloud_') ||
                 song.url.contains('youtube.com') || song.url.contains('youtu.be') ||
                 song.url.contains('soundcloud.com')) {
        // Download and convert through local Python backend
        downloadUrl = 'http://localhost:8080/download?url=${Uri.encodeComponent(song.url)}';
      }

      final response = await http.get(Uri.parse(downloadUrl));
      if (response.statusCode == 200) {
        final appDir = await getApplicationDocumentsDirectory();
        final filename = '${song.id}.mp3';
        final file = File('${appDir.path}/$filename');
        await file.writeAsBytes(response.bodyBytes);

        final downloadedSong = song.copyWith(
          url: file.path,
          isLocal: true,
        );

        final updatedList = [...state.downloadedSongs, downloadedSong];

        final prefs = await SharedPreferences.getInstance();
        final jsonList = updatedList.map((e) => json.encode(e.toJson())).toList();
        await prefs.setStringList('downloaded_songs', jsonList);

        state = state.copyWith(
          downloadedSongs: updatedList,
          statuses: {...state.statuses, song.id: DownloadStatus.completed},
          progress: {...state.progress, song.id: 1.0},
        );
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      state = state.copyWith(
        statuses: {...state.statuses, song.id: DownloadStatus.failed},
      );
    }
  }

  Future<void> deleteDownloadedSong(String songId) async {
    final song = state.downloadedSongs.firstWhere((s) => s.id == songId);
    try {
      final file = File(song.url);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}

    final updatedList = state.downloadedSongs.where((s) => s.id != songId).toList();
    final prefs = await SharedPreferences.getInstance();
    final jsonList = updatedList.map((e) => json.encode(e.toJson())).toList();
    await prefs.setStringList('downloaded_songs', jsonList);

    state = state.copyWith(
      downloadedSongs: updatedList,
      statuses: {...state.statuses, songId: DownloadStatus.idle},
    );
  }
}

final downloadProvider = StateNotifierProvider<DownloadNotifier, DownloadState>((ref) {
  return DownloadNotifier();
});
