import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';
import '../providers/audio_provider.dart';
import '../providers/nav_provider.dart';
import 'retro_equalizer.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioState = ref.watch(audioProvider);
    final navNotifier = ref.read(navProvider.notifier);

    if (audioState.currentSong == null) {
      return const SizedBox.shrink();
    }

    final song = audioState.currentSong!;
    final double progress = audioState.duration.inMilliseconds > 0
        ? audioState.position.inMilliseconds / audioState.duration.inMilliseconds
        : 0.0;

    return GestureDetector(
      onTap: () {
        navNotifier.setPlayerExpanded(true);
      },
      child: Container(
        height: 68,
        decoration: const BoxDecoration(
          color: RetroColors.cream,
          border: Border(
            top: BorderSide(color: RetroColors.black, width: 2.0),
            left: BorderSide(color: RetroColors.black, width: 2.0),
            right: BorderSide(color: RetroColors.black, width: 2.0),
          ),
        ),
        child: Column(
          children: [
            // Linear Progress Bar (custom retro look)
            Container(
              height: 4,
              width: double.infinity,
              color: RetroColors.black.withOpacity(0.1),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  color: RetroColors.deepRed,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  children: [
                    // Equalizer visualizer indicator
                    RetroEqualizer(
                      isPlaying: audioState.isPlaying,
                      barCount: 4,
                      barWidth: 4,
                      maxHeight: 28,
                    ),
                    const SizedBox(width: 12),
                    // Track Title & Artist
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title.toUpperCase(),
                            style: GoogleFonts.pressStart2p(
                              fontSize: 8,
                              color: RetroColors.black,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            song.artist.toUpperCase(),
                            style: GoogleFonts.shareTechMono(
                              fontSize: 12,
                              color: RetroColors.navyBlue,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Controls: Play/Pause, Next
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildControlButton(
                          icon: audioState.isPlaying ? Icons.pause : Icons.play_arrow,
                          onTap: () {
                            if (audioState.isPlaying) {
                              ref.read(audioProvider.notifier).pause();
                            } else {
                              ref.read(audioProvider.notifier).resume();
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildControlButton(
                          icon: Icons.skip_next,
                          onTap: () {
                            ref.read(audioProvider.notifier).next();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: RetroColors.cream,
          border: Border.all(color: RetroColors.black, width: 2),
        ),
        child: Center(
          child: Icon(
            icon,
            size: 16,
            color: RetroColors.black,
          ),
        ),
      ),
    );
  }
}
