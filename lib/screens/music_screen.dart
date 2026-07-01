import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';
import '../providers/audio_provider.dart';
import '../providers/playlist_provider.dart';
import '../widgets/retro_button.dart';
import '../widgets/retro_text_field.dart';
import '../widgets/retro_window.dart';
import '../models/song_model.dart';

class MusicScreen extends ConsumerStatefulWidget {
  const MusicScreen({super.key});

  @override
  ConsumerState<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends ConsumerState<MusicScreen> {
  String _searchQuery = '';
  String _sortBy = 'title'; // 'title', 'artist', 'album'

  void _showAddToPlaylistDialog(SongModel song) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final playlists = ref.watch(playlistProvider);
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: RetroWindow(
                  title: 'ADD TO PLAYLIST',
                  onClose: () => Navigator.of(ctx).pop(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 12),
                      Text(
                        'SELECT PLAYLIST FOR:\n"${song.title.toUpperCase()}"',
                        style: GoogleFonts.pressStart2p(
                          fontSize: 8,
                          color: RetroColors.black,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      playlists.isEmpty
                          ? Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: RetroColors.black, width: 1.5),
                              ),
                              child: Text(
                                'NO PLAYLISTS DETECTED.\nCREATE A PLAYLIST ON THE HOME TAB FIRST.',
                                style: GoogleFonts.pressStart2p(
                                  fontSize: 7,
                                  color: RetroColors.darkGrey,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : Flexible(
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: playlists.map((playlist) {
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        border: Border.all(color: RetroColors.black, width: 1.5),
                                      ),
                                      child: ListTile(
                                        dense: true,
                                        leading: const Icon(Icons.folder, color: Colors.amber),
                                        title: Text(
                                          playlist.name.toUpperCase(),
                                          style: GoogleFonts.pressStart2p(fontSize: 8, color: RetroColors.black),
                                        ),
                                        trailing: const Icon(Icons.add, color: RetroColors.black),
                                        onTap: () {
                                          ref
                                              .read(playlistProvider.notifier)
                                              .addSongToPlaylist(playlist.id, song);
                                          Navigator.of(ctx).pop();
                                          _showRetroSuccessDialog('Track added successfully!');
                                        },
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                      const SizedBox(height: 16),
                      RetroButton(
                        text: 'CLOSE',
                        width: 100,
                        onTap: () => Navigator.of(ctx).pop(),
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

  void _showRetroSuccessDialog(String msg) {
    showDialog(
      context: context,
      builder: (ctx) => Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: RetroWindow(
              title: 'TASK COMPLETE',
              width: 250,
              onClose: () => Navigator.of(ctx).pop(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  const Icon(Icons.check_circle_outline, color: Colors.green, size: 36),
                  const SizedBox(height: 12),
                  Text(
                    msg.toUpperCase(),
                    style: GoogleFonts.shareTechMono(
                      fontSize: 14,
                      color: RetroColors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  RetroButton(
                    text: 'OK',
                    width: 85,
                    onTap: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioState = ref.watch(audioProvider);
    final audioNotifier = ref.read(audioProvider.notifier);

    // Apply Search Filter
    List<SongModel> filteredSongs = audioState.localSongs.where((song) {
      final query = _searchQuery.toLowerCase();
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query) ||
          song.album.toLowerCase().contains(query);
    }).toList();

    // Apply Sorting
    filteredSongs.sort((a, b) {
      if (_sortBy == 'artist') {
        return a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
      } else if (_sortBy == 'album') {
        return a.album.toLowerCase().compareTo(b.album.toLowerCase());
      } else {
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Search Box
            RetroTextField(
              hintText: 'SEARCH DISK C:...',
              prefixIcon: const Icon(Icons.search, color: RetroColors.black, size: 20),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
            ),
            const SizedBox(height: 12),

            // Folder selector widget
            if (audioState.selectedFolderPath != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: RetroColors.black, width: 2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.folder_open, color: Colors.amber, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'DRIVE: ${audioState.selectedFolderPath!}',
                        style: GoogleFonts.shareTechMono(
                          fontSize: 12,
                          color: RetroColors.black,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        audioNotifier.selectFolder();
                      },
                      child: Text(
                        '[CHANGE]',
                        style: GoogleFonts.shareTechMono(
                          fontSize: 11,
                          color: RetroColors.deepRed,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: RetroColors.grey.withValues(alpha: 0.1),
                  border: Border.all(color: RetroColors.black, width: 2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'NO FOLDER SELECTED',
                        style: GoogleFonts.pressStart2p(
                          fontSize: 7,
                          color: RetroColors.darkGrey,
                        ),
                      ),
                    ),
                    RetroButton(
                      text: 'CHOOSE',
                      width: 80,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      onTap: () {
                        audioNotifier.selectFolder();
                      },
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 4),

            // Controls row: Sort & Scan Buttons
            Row(
              children: [
                // Sort dropdown wrapper
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: RetroColors.black, width: 2),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _sortBy,
                        dropdownColor: Colors.white,
                        icon: const Icon(Icons.arrow_drop_down, color: RetroColors.black),
                        style: GoogleFonts.shareTechMono(
                          fontSize: 13,
                          color: RetroColors.black,
                          fontWeight: FontWeight.bold,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'title', child: Text('SORT BY: TITLE')),
                          DropdownMenuItem(value: 'artist', child: Text('SORT BY: ARTIST')),
                          DropdownMenuItem(value: 'album', child: Text('SORT BY: ALBUM')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _sortBy = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Scan Button
                RetroButton(
                  width: 90,
                  backgroundColor: RetroColors.navyBlue,
                  textColor: RetroColors.cream,
                  onTap: () {
                    audioNotifier.scanLocalSongs();
                  },
                  child: audioState.isScanning
                      ? const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(RetroColors.cream),
                          ),
                        )
                      : Text(
                          'SCAN',
                          style: GoogleFonts.pressStart2p(
                            fontSize: 9,
                            color: RetroColors.cream,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Main Songs List or Scanning status
            Expanded(
              child: audioState.isScanning
                  ? Center(
                      child: RetroWindow(
                        title: 'DISK_SCAN.EXE',
                        width: 250,
                        showHeaderControls: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 12),
                            Text(
                              'READING SECTORS...',
                              style: GoogleFonts.pressStart2p(fontSize: 8, color: RetroColors.black),
                            ),
                            const SizedBox(height: 16),
                            const LinearProgressIndicator(
                              color: RetroColors.deepRed,
                              backgroundColor: RetroColors.grey,
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    )
                  : filteredSongs.isEmpty
                      ? Center(
                          child: Text(
                            'NO TRACKS INDEXED.\nCLICK SCAN TO SEARCH LOCAL DRIVE.',
                            style: GoogleFonts.pressStart2p(
                              fontSize: 8,
                              color: RetroColors.darkGrey,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : RetroWindow(
                          title: 'LOCAL_DISK.EXE',
                          showHeaderControls: false,
                          padding: EdgeInsets.zero,
                          child: ListView.builder(
                            itemCount: filteredSongs.length,
                            itemBuilder: (context, index) {
                              final song = filteredSongs[index];
                              final isCurrent = audioState.currentSong?.id == song.id;

                              return Container(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: RetroColors.black, width: 1.5),
                                  ),
                                ),
                                child: ListTile(
                                  dense: true,
                                  selected: isCurrent,
                                  selectedTileColor: RetroColors.navyBlue.withValues(alpha: 0.08),
                                  leading: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: isCurrent ? RetroColors.deepRed : RetroColors.cream,
                                      border: Border.all(color: RetroColors.black, width: 1.5),
                                    ),
                                    child: Center(
                                      child: Icon(
                                        isCurrent ? Icons.music_note : Icons.album,
                                        size: 16,
                                        color: isCurrent ? RetroColors.cream : RetroColors.black,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    song.title.toUpperCase(),
                                    style: GoogleFonts.pressStart2p(
                                      fontSize: 8,
                                      color: isCurrent ? RetroColors.deepRed : RetroColors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    song.artist.toUpperCase(),
                                    style: GoogleFonts.shareTechMono(
                                      fontSize: 12,
                                      color: RetroColors.navyBlue,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.playlist_add,
                                      color: RetroColors.black,
                                    ),
                                    onPressed: () => _showAddToPlaylistDialog(song),
                                  ),
                                  onTap: () {
                                    audioNotifier.play(song, filteredSongs);
                                  },
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
