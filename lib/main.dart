import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme/retro_colors.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/navigation_holder.dart';

void main() {
  // Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: RetroApp(),
    ),
  );
}

class RetroApp extends ConsumerWidget {
  const RetroApp({Key? key}) : super(key: key);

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
          inactiveTrackColor: RetroColors.black.withOpacity(0.1),
          overlayColor: Colors.transparent,
        ),
      ),
      home: authState.isLoggedIn ? const NavigationHolder() : const LoginScreen(),
    );
  }
}
