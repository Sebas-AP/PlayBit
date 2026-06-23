import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';

class PlaylistNotifier extends StateNotifier<List<PlaylistModel>> {
  PlaylistNotifier() : super([]) {
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList('user_playlists') ?? [];
    final playlists = jsonList
        .map((e) => PlaylistModel.fromJson(json.decode(e) as Map<String, dynamic>))
        .toList();
    state = playlists;
  }

  Future<void> createPlaylist(String name) async {
    if (name.trim().isEmpty) return;
    final newPlaylist = PlaylistModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      songs: [],
    );
    state = [...state, newPlaylist];
    await _savePlaylists();
  }

  Future<void> addSongToPlaylist(String playlistId, SongModel song) async {
    state = state.map((p) {
      if (p.id == playlistId) {
        if (p.songs.any((s) => s.id == song.id)) return p; // Avoid duplicates
        return p.copyWith(songs: [...p.songs, song]);
      }
      return p;
    }).toList();
    await _savePlaylists();
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    state = state.map((p) {
      if (p.id == playlistId) {
        return p.copyWith(songs: p.songs.where((s) => s.id != songId).toList());
      }
      return p;
    }).toList();
    await _savePlaylists();
  }

  Future<void> deletePlaylist(String playlistId) async {
    state = state.where((p) => p.id != playlistId).toList();
    await _savePlaylists();
  }

  Future<void> _savePlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = state.map((e) => json.encode(e.toJson())).toList();
    await prefs.setStringList('user_playlists', jsonList);
  }
}

final playlistProvider = StateNotifierProvider<PlaylistNotifier, List<PlaylistModel>>((ref) {
  return PlaylistNotifier();
});
