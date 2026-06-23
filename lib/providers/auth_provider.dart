import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthState {
  final bool isLoggedIn;
  final String username;
  final String? error;

  AuthState({
    required this.isLoggedIn,
    required this.username,
    this.error,
  });

  AuthState copyWith({
    bool? isLoggedIn,
    String? username,
    String? error,
  }) {
    return AuthState(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      username: username ?? this.username,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(AuthState(isLoggedIn: false, username: '')) {
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final username = prefs.getString('username') ?? '';
    if (isLoggedIn) {
      state = AuthState(isLoggedIn: true, username: username);
    }
  }

  Future<bool> login(String username, String password) async {
    // Basic mock authentication: Reject empty inputs
    if (username.trim().isEmpty || password.trim().isEmpty) {
      state = state.copyWith(error: 'Fields cannot be empty!');
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('username', username);
    state = AuthState(isLoggedIn: true, username: username);
    return true;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('isLoggedIn');
    await prefs.remove('username');
    state = AuthState(isLoggedIn: false, username: '');
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
