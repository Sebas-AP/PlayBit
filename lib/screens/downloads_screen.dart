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
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  final _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audioState = ref.watch(audioProvider);
    final downloadState = ref.watch(downloadProvider);
    final downloadNotifier = ref.read(downloadProvider.notifier);
    final audioNotifier = ref.read(audioProvider.notifier);

    final filteredOnlineSongs = audioState.onlineSongs;

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Net catalog query text input Row
            Row(
              children: [
                Expanded(
                  child: RetroTextField(
                    controller: _searchController,
                    hintText: 'SEARCH ONLINE DB...',
                    prefixIcon: const Icon(Icons.language, color: RetroColors.black, size: 20),
                  ),
                ),
                const SizedBox(width: 12),
                RetroButton(
                  text: 'DIAL',
                  width: 80,
                  onTap: () async {
                    setState(() {
                      _isSearching = true;
                    });
                    await audioNotifier.searchOnlineSongs(_searchController.text);
                    setState(() {
                      _isSearching = false;
                    });
                  },
                ),
              ],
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
                  'NET MULTI-SOURCE: YT / SC / IA CONNECTED - 56.6Kbps',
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
              child: _isSearching
                  ? Center(
                      child: RetroWindow(
                        title: 'DIAL_UP.EXE',
                        width: 250,
                        showHeaderControls: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 12),
                            Text(
                              'CONNECTING TO SERVER...',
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
                  : filteredOnlineSongs.isEmpty
                      ? Center(
                          child: Text(
                            'NO REMOTE AUDIO FOUND.\nENTER QUERY AND CLICK DIAL.',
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
                                  selectedTileColor: RetroColors.navyBlue.withValues(alpha: 0.08),
                                  leading: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: isCurrent ? RetroColors.deepRed : RetroColors.cream,
                                      border: Border.all(color: RetroColors.black, width: 1.5),
                                    ),
                                    child: song.albumArtUrl != null
                                        ? Image.network(
                                            song.albumArtUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) => Center(
                                              child: Icon(
                                                isCurrent ? Icons.music_note : Icons.album,
                                                size: 16,
                                                color: isCurrent ? RetroColors.cream : RetroColors.black,
                                              ),
                                            ),
                                          )
                                        : Center(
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
