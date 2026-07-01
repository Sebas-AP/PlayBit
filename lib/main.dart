import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'theme/retro_colors.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/navigation_holder.dart';

Process? _backendProcess;

Future<void> _startBackendServer() async {
  if (!kIsWeb && (Platform.isLinux || Platform.isMacOS || Platform.isWindows)) {
    try {
      final serverFile = File('backend/server.py');
      if (await serverFile.exists()) {
        _backendProcess = await Process.start('python3', [serverFile.path]);
        debugPrint('Python backend server started on port 8080 (PID: ${_backendProcess?.pid})');
      } else {
        debugPrint('backend/server.py not found, skipping server startup');
      }
    } catch (e) {
      debugPrint('Error starting Python backend server: $e');
    }
  }
}

Future<void> main() async {
  // Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Start the Python backend server
  await _startBackendServer();
  
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    try {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'com.retro.reproductor.channel.audio',
        androidNotificationChannelName: 'Retroamp Playback',
        androidNotificationOngoing: true,
      );
    } catch (e) {
      debugPrint('Error initializing JustAudioBackground: $e');
    }
  }

  runApp(
    const ProviderScope(
      child: RetroApp(),
    ),
  );
}

class RetroApp extends ConsumerWidget {
  const RetroApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return MaterialApp(
      title: 'RETROAMP 95',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: RetroColors.cream,
        useMaterial3: true,
        sliderTheme: SliderThemeData(
          trackHeight: 6,
          activeTrackColor: RetroColors.deepRed,
          inactiveTrackColor: RetroColors.black.withValues(alpha: 0.1),
          overlayColor: Colors.transparent,
        ),
      ),
      home: authState.isLoggedIn ? const NavigationHolder() : const LoginScreen(),
    );
  }
}
