import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_client.dart';

class AuthService {
  SupabaseClient get _client => SupabaseConfig.client;

  User? get currentUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;
  bool get isAuthenticated => currentUser != null;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<AuthResponse> register({
    required String email,
    required String password,
    required String displayName,
  }) {
    if (!SupabaseConfig.isConfigured) throw StateError('Supabase no está configurado.');
    return _client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      data: {'display_name': displayName.trim()},
    );
  }

  Future<AuthResponse> login({required String email, required String password}) {
    if (!SupabaseConfig.isConfigured) throw StateError('Supabase no está configurado.');
    return _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  Future<void> recoverPassword(String email) {
    return _client.auth.resetPasswordForEmail(
      email.trim().toLowerCase(),
      redirectTo: 'elclave://reset-password',
    );
  }

  Future<void> signOut() => _client.auth.signOut();
}
