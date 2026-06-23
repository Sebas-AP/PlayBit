import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/playlist_provider.dart';
import '../providers/audio_provider.dart';
import '../widgets/retro_window.dart';
import '../widgets/retro_button.dart';
import '../widgets/retro_text_field.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({Key? key}) : super(key: key);

  void _showCreatePlaylistDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: RetroWindow(
              title: 'CREATE PLAYLIST',
              onClose: () => Navigator.of(ctx).pop(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  RetroTextField(
                    controller: controller,
                    label: 'Playlist Name',
                    hintText: 'My Retro Hits',
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      RetroButton(
                        text: 'CANCEL',
                        width: 80,
                        backgroundColor: RetroColors.cream,
                        onTap: () => Navigator.of(ctx).pop(),
                      ),
                      const SizedBox(width: 12),
                      RetroButton(
                        text: 'OK',
                        width: 80,
                        backgroundColor: RetroColors.navyBlue,
                        textColor: RetroColors.cream,
                        onTap: () {
                          if (controller.text.trim().isNotEmpty) {
                            ref.read(playlistProvider.notifier).createPlaylist(controller.text.trim());
                          }
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showPlaylistDetailsDialog(BuildContext context, WidgetRef ref, PlaylistModel playlist) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            // Watch playlists to update the dialog if items are removed
            final playlists = ref.watch(playlistProvider);
            final currentPlaylist = playlists.firstWhere((p) => p.id == playlist.id, orElse: () => playlist);

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: RetroWindow(
                  title: 'PLAYLIST: ${currentPlaylist.name.toUpperCase()}',
                  height: 380,
                  onClose: () => Navigator.of(ctx).pop(),
                  child: Column(
                    children: [
                      Expanded(
                        child: currentPlaylist.songs.isEmpty
                            ? Center(
                                child: Text(
                                  'NO SONGS ADDED YET.',
                                  style: GoogleFonts.pressStart2p(
                                    fontSize: 8,
                                    color: RetroColors.darkGrey,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : ListView.builder(
                                itemCount: currentPlaylist.songs.length,
                                itemBuilder: (context, index) {
                                  final song = currentPlaylist.songs[index];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(color: RetroColors.black, width: 1.5),
                                    ),
                                    child: ListTile(
                                      dense: true,
                                      title: Text(
                                        song.title.toUpperCase(),
                                        style: GoogleFonts.pressStart2p(fontSize: 8, color: RetroColors.black),
                                      ),
                                      subtitle: Text(
                                        song.artist.toUpperCase(),
                                        style: GoogleFonts.shareTechMono(fontSize: 12, color: RetroColors.navyBlue),
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.play_arrow, size: 18, color: Colors.green),
                                            onPressed: () {
                                              ref.read(audioProvider.notifier).play(song, currentPlaylist.songs);
                                              Navigator.of(ctx).pop();
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, size: 18, color: RetroColors.deepRed),
                                            onPressed: () {
                                              ref.read(playlistProvider.notifier).removeSongFromPlaylist(playlist.id, song.id);
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          RetroButton(
                            text: 'DELETE',
                            width: 100,
                            backgroundColor: RetroColors.deepRed,
                            textColor: RetroColors.cream,
                            onTap: () {
                              ref.read(playlistProvider.notifier).deletePlaylist(playlist.id);
                              Navigator.of(ctx).pop();
                            },
                          ),
                          RetroButton(
                            text: 'CLOSE',
                            width: 100,
                            onTap: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final playlists = ref.watch(playlistProvider);
    final audioState = ref.watch(audioProvider);

    // Calculate Top Listened Songs based on playCounts
    final allSongs = [...audioState.localSongs, ...audioState.onlineSongs];
    final uniqueAllSongs = <String, SongModel>{};
    for (var s in allSongs) {
      uniqueAllSongs[s.id] = s;
    }

    final sortedSongs = uniqueAllSongs.values.toList()
      ..sort((a, b) {
        final countA = audioState.playCounts[a.id] ?? 0;
        final countB = audioState.playCounts[b.id] ?? 0;
        return countB.compareTo(countA); // Descending order
      });

    // Take top 5
    final topListened = sortedSongs.where((s) => (audioState.playCounts[s.id] ?? 0) > 0).take(5).toList();

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Welcome Header Window
              RetroWindow(
                title: 'SYSTEM STATUS',
                showHeaderControls: false,
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: RetroColors.deepRed,
                        border: Border.all(color: RetroColors.black, width: 2),
                      ),
                      child: const Center(
                        child: Icon(Icons.computer, color: RetroColors.cream, size: 28),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WELCOME, ${authState.username.toUpperCase()}!',
                            style: GoogleFonts.pressStart2p(
                              fontSize: 10,
                              color: RetroColors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'BOOT STATUS: SUCCESSFUL\nDRIVE C: ACTIVE',
                            style: GoogleFonts.shareTechMono(
                              fontSize: 11,
                              color: RetroColors.navyBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.power_settings_new, color: RetroColors.deepRed, size: 24),
                      onPressed: () {
                        ref.read(authProvider.notifier).logout();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Playlists Section Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'MY PLAYLISTS',
                    style: GoogleFonts.pressStart2p(
                      fontSize: 12,
                      color: RetroColors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  RetroButton(
                    text: 'NEW +',
                    width: 70,
                    padding: const EdgeInsets.all(4),
                    onTap: () => _showCreatePlaylistDialog(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Playlists horizontal list / Folder icons
              playlists.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: RetroColors.black, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          'NO PLAYLISTS AVAILABLE.\nCLICK NEW TO INITIALIZE.',
                          style: GoogleFonts.pressStart2p(
                            fontSize: 8,
                            color: RetroColors.darkGrey,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : SizedBox(
                      height: 104,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: playlists.length,
                        itemBuilder: (context, index) {
                          final playlist = playlists[index];
                          return GestureDetector(
                            onTap: () => _showPlaylistDetailsDialog(context, ref, playlist),
                            child: Container(
                              width: 96,
                              margin: const EdgeInsets.only(right: 12, bottom: 8),
                              decoration: BoxDecoration(
                                color: RetroColors.cream,
                                border: Border.all(color: RetroColors.black, width: 2),
                                boxShadow: const [
                                  BoxShadow(
                                    color: RetroColors.black,
                                    offset: Offset(3, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.folder,
                                    color: Colors.amber,
                                    size: 32,
                                  ),
                                  const SizedBox(height: 4),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                    child: Text(
                                      playlist.name.toUpperCase(),
                                      style: GoogleFonts.pressStart2p(
                                        fontSize: 7,
                                        color: RetroColors.black,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${playlist.songs.length} TRK',
                                    style: GoogleFonts.shareTechMono(
                                      fontSize: 10,
                                      color: RetroColors.darkGrey,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
              const SizedBox(height: 24),

              // Top Listened Section Title
              Text(
                'TOP PLAYED TRACKS',
                style: GoogleFonts.pressStart2p(
                  fontSize: 12,
                  color: RetroColors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Top Listened list
              topListened.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: RetroColors.black, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          'NO PLAYBACK HISTORY YET.\nSTART PLAYING MUSIC TO SCAN.',
                          style: GoogleFonts.pressStart2p(
                            fontSize: 8,
                            color: RetroColors.darkGrey,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : RetroWindow(
                      title: 'WINSTAT.EXE',
                      showHeaderControls: false,
                      padding: EdgeInsets.zero,
                      child: ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: topListened.length,
                        itemBuilder: (context, index) {
                          final song = topListened[index];
                          final count = audioState.playCounts[song.id] ?? 0;
                          return Container(
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: RetroColors.black, width: 1.5),
                              ),
                            ),
                            child: ListTile(
                              dense: true,
                              leading: Text(
                                '#0${index + 1}',
                                style: GoogleFonts.pressStart2p(
                                  fontSize: 8,
                                  color: RetroColors.deepRed,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              title: Text(
                                song.title.toUpperCase(),
                                style: GoogleFonts.pressStart2p(
                                  fontSize: 8,
                                  color: RetroColors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                song.artist.toUpperCase(),
                                style: GoogleFonts.shareTechMono(
                                  fontSize: 12,
                                  color: RetroColors.navyBlue,
                                ),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: RetroColors.navyBlue,
                                  border: Border.all(color: RetroColors.black, width: 1),
                                ),
                                child: Text(
                                  '$count PLAYS',
                                  style: GoogleFonts.shareTechMono(
                                    fontSize: 10,
                                    color: RetroColors.cream,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              onTap: () {
                                ref.read(audioProvider.notifier).play(song, topListened);
                              },
                            ),
                          );
                        },
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
