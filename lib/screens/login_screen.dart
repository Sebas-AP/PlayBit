import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';
import '../providers/auth_provider.dart';
import '../widgets/retro_window.dart';
import '../widgets/retro_button.dart';
import '../widgets/retro_text_field.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    final authNotifier = ref.read(authProvider.notifier);
    final success = await authNotifier.login(
      _usernameController.text,
      _passwordController.text,
    );

    if (!success) {
      final error = ref.read(authProvider).error ?? 'Invalid login credentials.';
      _showRetroError(error);
    }
  }

  void _showRetroError(String message) {
    showDialog(
      context: context,
      builder: (ctx) => Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: RetroWindow(
              title: 'SYSTEM ERROR',
              showHeaderControls: true,
              showCloseButton: true,
              onClose: () => Navigator.of(ctx).pop(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  const Icon(
                    Icons.error_outline,
                    color: RetroColors.deepRed,
                    size: 40,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message.toUpperCase(),
                    style: GoogleFonts.shareTechMono(
                      fontSize: 14,
                      color: RetroColors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  RetroButton(
                    text: 'OK',
                    width: 100,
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
    return Scaffold(
      backgroundColor: RetroColors.navyBlue,
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: RetroWindow(
              title: 'RETRO OS SETUP v1.0',
              showHeaderControls: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  // App Title / Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(
                      color: RetroColors.deepRed,
                      border: Border.all(color: RetroColors.black, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        'RETROAMP 95',
                        style: GoogleFonts.pressStart2p(
                          color: RetroColors.cream,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Insert user credentials to boot player.',
                    style: GoogleFonts.shareTechMono(
                      color: RetroColors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  // Username Field
                  RetroTextField(
                    controller: _usernameController,
                    label: 'Username',
                    hintText: 'Enter retro_user',
                  ),
                  const SizedBox(height: 16),
                  // Password Field
                  RetroTextField(
                    controller: _passwordController,
                    label: 'Password',
                    hintText: '••••••••',
                    obscureText: true,
                  ),
                  const SizedBox(height: 24),
                  // Login Button
                  RetroButton(
                    text: 'RUN SYSTEM',
                    onTap: _handleLogin,
                  ),
                  const SizedBox(height: 12),
                  // Technical info / footer
                  Text(
                    'System RAM: 640KB required.\nBuilt with Flutter & Riverpod.',
                    style: GoogleFonts.shareTechMono(
                      color: RetroColors.darkGrey,
                      fontSize: 10,
                    ),
                    textAlign: TextAlign.center,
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
