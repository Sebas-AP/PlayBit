import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';
import '../providers/audio_provider.dart';
import '../providers/download_provider.dart';
import '../widgets/retro_button.dart';
import '../widgets/retro_text_field.dart';
import '../widgets/retro_window.dart';

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final audioState = ref.watch(audioProvider);
    final downloadState = ref.watch(downloadProvider);
    final downloadNotifier = ref.read(downloadProvider.notifier);
    final audioNotifier = ref.read(audioProvider.notifier);

    // Filter available online songs by search query
    final filteredOnlineSongs = audioState.onlineSongs.where((song) {
      final query = _searchQuery.toLowerCase();
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query) ||
          song.album.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Net catalog query text input
            RetroTextField(
              hintText: 'SEARCH ONLINE DB...',
              prefixIcon: const Icon(Icons.language, color: RetroColors.black, size: 20),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
            ),
            const SizedBox(height: 16),

            // Online database status bar
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: RetroColors.navyBlue,
                border: Border.all(color: RetroColors.black, width: 2),
              ),
              child: Center(
                child: Text(
                  'NET INTERNET ARCHIVE CONNECTED - 28.8Kbps',
                  style: GoogleFonts.pressStart2p(
                    fontSize: 7,
                    color: RetroColors.cream,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Search results container
            Expanded(
              child: filteredOnlineSongs.isEmpty
                  ? Center(
                      child: Text(
                        'NO REMOTE AUDIO FOUND.\nCHECK QUERY AND DIAL-UP CONNECTION.',
                        style: GoogleFonts.pressStart2p(
                          fontSize: 8,
                          color: RetroColors.darkGrey,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : RetroWindow(
                      title: 'REMOTE_CATALOG.EXE',
                      showHeaderControls: false,
                      padding: EdgeInsets.zero,
                      child: ListView.builder(
                        itemCount: filteredOnlineSongs.length,
                        itemBuilder: (context, index) {
                          final song = filteredOnlineSongs[index];
                          final isCurrent = audioState.currentSong?.id == song.id;
                          final status = downloadState.statuses[song.id] ?? DownloadStatus.idle;

                          // Check if already in downloaded songs
                          final isAlreadyDownloaded =
                              downloadState.downloadedSongs.any((s) => s.id == song.id);

                          return Container(
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: RetroColors.black, width: 1.5),
                              ),
                            ),
                            child: ListTile(
                              dense: true,
                              selected: isCurrent,
                              selectedTileColor: RetroColors.navyBlue.withOpacity(0.08),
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
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Preview Play Button
                                  GestureDetector(
                                    onTap: () {
                                      audioNotifier.play(song, filteredOnlineSongs);
                                    },
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: isCurrent && audioState.isPlaying
                                            ? Colors.green
                                            : RetroColors.cream,
                                        border: Border.all(color: RetroColors.black, width: 1.5),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          isCurrent && audioState.isPlaying
                                              ? Icons.pause
                                              : Icons.play_arrow,
                                          size: 14,
                                          color: isCurrent && audioState.isPlaying
                                              ? RetroColors.cream
                                              : Colors.green,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // Download Status Trigger
                                  if (isAlreadyDownloaded)
                                    IconButton(
                                      icon: const Icon(
                                        Icons.save,
                                        color: Colors.green,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        // Option to delete
                                        _showDeleteConfirmDialog(song.id, song.title);
                                      },
                                    )
                                  else if (status == DownloadStatus.downloading)
                                    const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(RetroColors.deepRed),
                                      ),
                                    )
                                  else if (status == DownloadStatus.failed)
                                    IconButton(
                                      icon: const Icon(
                                        Icons.error_outline,
                                        color: RetroColors.deepRed,
                                      ),
                                      onPressed: () {
                                        downloadNotifier.downloadSong(song);
                                      },
                                    )
                                  else
                                    GestureDetector(
                                      onTap: () {
                                        downloadNotifier.downloadSong(song);
                                      },
                                      child: Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: RetroColors.cream,
                                          border: Border.all(color: RetroColors.black, width: 1.5),
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.download,
                                            size: 14,
                                            color: RetroColors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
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

  void _showDeleteConfirmDialog(String songId, String songTitle) {
    showDialog(
      context: context,
      builder: (ctx) => Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: RetroWindow(
              title: 'CONFIRM DELETE',
              width: 260,
              onClose: () => Navigator.of(ctx).pop(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    'DELETE "${songTitle.toUpperCase()}" FROM DRIVE C:?',
                    style: GoogleFonts.pressStart2p(
                      fontSize: 8,
                      color: RetroColors.black,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      RetroButton(
                        text: 'NO',
                        width: 80,
                        onTap: () => Navigator.of(ctx).pop(),
                      ),
                      RetroButton(
                        text: 'YES',
                        width: 80,
                        backgroundColor: RetroColors.deepRed,
                        textColor: RetroColors.cream,
                        onTap: () {
                          ref.read(downloadProvider.notifier).deleteDownloadedSong(songId);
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
}
