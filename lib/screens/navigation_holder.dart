import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';
import '../providers/nav_provider.dart';
import '../widgets/mini_player.dart';
import 'home_screen.dart';
import 'music_screen.dart';
import 'downloads_screen.dart';
import 'player_screen.dart';

class NavigationHolder extends ConsumerWidget {
  const NavigationHolder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navState = ref.watch(navProvider);

    // Active Screen based on tab selection
    final Widget currentScreen;
    switch (navState.selectedIndex) {
      case 0:
        currentScreen = const HomeScreen();
        break;
      case 1:
        currentScreen = const MusicScreen();
        break;
      case 2:
        currentScreen = const DownloadsScreen();
        break;
      default:
        currentScreen = const HomeScreen();
    }

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: Stack(
        children: [
          Column(
            children: [
              // Main content
              Expanded(
                child: SafeArea(
                  bottom: false,
                  child: currentScreen,
                ),
              ),
              // Mini Player
              const MiniPlayer(),
              // Custom Bottom Navigation Bar
              Container(
                height: 56,
                decoration: const BoxDecoration(
                  color: RetroColors.cream,
                  border: Border(
                    top: BorderSide(color: RetroColors.black, width: 2.0),
                  ),
                ),
                child: Row(
                  children: [
                    _buildTab(context, ref, index: 0, label: 'HOME', icon: Icons.home),
                    _buildTab(context, ref, index: 1, label: 'MUSIC', icon: Icons.library_music),
                    _buildTab(context, ref, index: 2, label: 'DOWNLOADS', icon: Icons.download),
                  ],
                ),
              ),
            ],
          ),
          // Animated Slide Up Full Player Screen
          AnimatedSlide(
            offset: navState.isPlayerExpanded ? Offset.zero : const Offset(0.0, 1.0),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: const PlayerScreen(),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(
    BuildContext context,
    WidgetRef ref, {
    required int index,
    required String label,
    required IconData icon,
  }) {
    final navState = ref.watch(navProvider);
    final isActive = navState.selectedIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          ref.read(navProvider.notifier).setTab(index);
        },
        child: Container(
          decoration: BoxDecoration(
            color: isActive ? RetroColors.navyBlue : RetroColors.cream,
            border: Border(
              left: index > 0 ? const BorderSide(color: RetroColors.black, width: 1) : BorderSide.none,
              right: index < 2 ? const BorderSide(color: RetroColors.black, width: 1) : BorderSide.none,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isActive ? RetroColors.cream : RetroColors.black,
                size: 20,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: GoogleFonts.pressStart2p(
                  fontSize: 8,
                  color: isActive ? RetroColors.cream : RetroColors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// Helper navigation route to animate opening the full screen player using slide
class FullPlayerRoute extends PageRouteBuilder {
  FullPlayerRoute()
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => const PlayerScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(0.0, 1.0);
            const end = Offset.zero;
            const curve = Curves.easeInOut;
            var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
        );
}
