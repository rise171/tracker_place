import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/supabase.dart';

class AuthService {
  final SupabaseClient _client = SupabaseClientProvider.client;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception('Ошибка входа: $e');
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signUp(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception('Ошибка регистрации: $e');
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  User? get currentUser => _client.auth.currentUser;

  /// Обновление имени пользователя в user_metadata
  Future<void> updateUserName(String name) async {
    final user = currentUser;
    if (user == null) throw Exception('Пользователь не авторизован');

    try {
      await _client.auth.updateUser(
        UserAttributes(
          data: {'name': name}, // вот здесь обновляем user_metadata
        ),
      );
    } catch (e) {
      throw Exception('Ошибка обновления имени: $e');
    }
  }
}
