import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';
import '../providers/audio_provider.dart';
import '../providers/nav_provider.dart';
import '../providers/download_provider.dart';
import '../widgets/retro_window.dart';
import '../widgets/retro_button.dart';
import '../widgets/retro_vinyl.dart';
import '../widgets/retro_equalizer.dart';

class RetroSliderThumbShape extends SliderComponentShape {
  final double thumbWidth;
  final double thumbHeight;

  const RetroSliderThumbShape({
    this.thumbWidth = 14,
    this.thumbHeight = 24,
  });

  @override
  Size getPreferredSize(bool isEnabled, bool isTransient) {
    return Size(thumbWidth, thumbHeight);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;

    final paint = Paint()
      ..color = RetroColors.cream
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = RetroColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final Rect rect = Rect.fromCenter(
      center: center,
      width: thumbWidth,
      height: thumbHeight,
    );

    // Paint thumb fill
    canvas.drawRect(rect, paint);
    // Paint thumb border
    canvas.drawRect(rect, borderPaint);

    // Draw 3 tiny vertical lines inside the thumb to make it look like a physical Win95 slider handle
    final linePaint = Paint()
      ..color = RetroColors.black
      ..strokeWidth = 1.0;

    canvas.drawLine(Offset(center.dx - 2, center.dy - 6), Offset(center.dx - 2, center.dy + 6), linePaint);
    canvas.drawLine(Offset(center.dx, center.dy - 6), Offset(center.dx, center.dy + 6), linePaint);
    canvas.drawLine(Offset(center.dx + 2, center.dy - 6), Offset(center.dx + 2, center.dy + 6), linePaint);
  }
}

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioState = ref.watch(audioProvider);
    final audioNotifier = ref.read(audioProvider.notifier);
    final navNotifier = ref.read(navProvider.notifier);
    final downloadState = ref.watch(downloadProvider);
    final downloadNotifier = ref.read(downloadProvider.notifier);

    // If no song is loaded, show empty screen
    if (audioState.currentSong == null) {
      return const Scaffold(
        backgroundColor: RetroColors.navyBlue,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final song = audioState.currentSong!;
    final isDownloaded = downloadState.downloadedSongs.any((s) => s.id == song.id);
    final downloadStatus = downloadState.statuses[song.id] ?? DownloadStatus.idle;

    return Scaffold(
      backgroundColor: RetroColors.navyBlue,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: RetroWindow(
            title: 'RETROAMP v1.20',
            onClose: () => navNotifier.setPlayerExpanded(false),
            showHeaderControls: true,
            height: double.infinity,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),

                  // Cover Art Window
                  Center(
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: RetroColors.black, width: 2),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Network artwork image background (subtle placeholder)
                          if (song.albumArtUrl != null)
                            Opacity(
                              opacity: 0.15,
                              child: Image.network(
                                song.albumArtUrl!,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(color: Colors.white),
                              ),
                            ),
                          // Spinning vinyl record
                          RetroVinyl(
                            isPlaying: audioState.isPlaying,
                            size: 160,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Track Info Title and Artist
                  Center(
                    child: Column(
                      children: [
                        Text(
                          song.title.toUpperCase(),
                          style: GoogleFonts.pressStart2p(
                            fontSize: 11,
                            color: RetroColors.black,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          song.artist.toUpperCase(),
                          style: GoogleFonts.shareTechMono(
                            fontSize: 15,
                            color: RetroColors.navyBlue,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Custom Retro progress slider & time indicators
                  Row(
                    children: [
                      Text(
                        _formatDuration(audioState.position),
                        style: GoogleFonts.shareTechMono(
                          fontSize: 13,
                          color: RetroColors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 6,
                            activeTrackColor: RetroColors.deepRed,
                            inactiveTrackColor: RetroColors.black.withValues(alpha: 0.1),
                            thumbShape: const RetroSliderThumbShape(),
                            overlayColor: Colors.transparent,
                          ),
                          child: Slider(
                            value: audioState.position.inMilliseconds.toDouble().clamp(
                              0.0,
                              audioState.duration.inMilliseconds.toDouble() > 0
                                  ? audioState.duration.inMilliseconds.toDouble()
                                  : 1.0,
                            ),
                            max: audioState.duration.inMilliseconds.toDouble() > 0
                                ? audioState.duration.inMilliseconds.toDouble()
                                : 1.0,
                            onChanged: (val) {
                              audioNotifier.seek(Duration(milliseconds: val.toInt()));
                            },
                          ),
                        ),
                      ),
                      Text(
                        _formatDuration(audioState.duration),
                        style: GoogleFonts.shareTechMono(
                          fontSize: 13,
                          color: RetroColors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Controls: Shuffle, Previous, Play/Pause, Next, Repeat
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Shuffle Button
                      RetroButton(
                        width: 44,
                        backgroundColor: audioState.isShuffle ? RetroColors.navyBlue : RetroColors.cream,
                        textColor: audioState.isShuffle ? RetroColors.cream : RetroColors.black,
                        padding: EdgeInsets.zero,
                        onTap: audioNotifier.toggleShuffle,
                        child: const Icon(Icons.shuffle, size: 18),
                      ),
                      // Previous Button
                      RetroButton(
                        width: 44,
                        padding: EdgeInsets.zero,
                        onTap: audioNotifier.previous,
                        child: const Icon(Icons.skip_previous, size: 18),
                      ),
                      // Play / Pause Button
                      RetroButton(
                        width: 56,
                        backgroundColor: RetroColors.deepRed,
                        textColor: RetroColors.cream,
                        padding: EdgeInsets.zero,
                        onTap: () {
                          if (audioState.isPlaying) {
                            audioNotifier.pause();
                          } else {
                            audioNotifier.resume();
                          }
                        },
                        child: Icon(
                          audioState.isPlaying ? Icons.pause : Icons.play_arrow,
                          size: 24,
                        ),
                      ),
                      // Next Button
                      RetroButton(
                        width: 44,
                        padding: EdgeInsets.zero,
                        onTap: audioNotifier.next,
                        child: const Icon(Icons.skip_next, size: 18),
                      ),
                      // Repeat Button
                      RetroButton(
                        width: 44,
                        backgroundColor: audioState.isRepeat ? RetroColors.navyBlue : RetroColors.cream,
                        textColor: audioState.isRepeat ? RetroColors.cream : RetroColors.black,
                        padding: EdgeInsets.zero,
                        onTap: audioNotifier.toggleRepeat,
                        child: const Icon(Icons.repeat, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Equalizer animation pane
                  RetroEqualizer(
                    isPlaying: audioState.isPlaying,
                    barCount: 16,
                    barWidth: 6,
                    maxHeight: 48,
                  ),
                  const SizedBox(height: 16),

                  // Lyrics header and Download info
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'LYRICS.TXT',
                        style: GoogleFonts.pressStart2p(
                          fontSize: 9,
                          color: RetroColors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      // Download indicator
                      if (!song.isLocal && !isDownloaded)
                        RetroButton(
                          text: downloadStatus == DownloadStatus.downloading ? 'WAIT' : 'GET',
                          width: 60,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          onTap: () {
                            downloadNotifier.downloadSong(song);
                          },
                        )
                      else if (isDownloaded || song.isLocal)
                        const Row(
                          children: [
                            Icon(Icons.save, color: Colors.green, size: 16),
                            SizedBox(width: 4),
                            Text('DISK C:', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Scrollable Lyrics container
                  Container(
                    height: 120,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: RetroColors.black, width: 2),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        song.lyrics,
                        style: GoogleFonts.shareTechMono(
                          fontSize: 13,
                          color: RetroColors.black,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
