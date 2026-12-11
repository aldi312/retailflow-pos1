import 'auth_user.dart';

abstract class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  Future<void> logout();

  Future<AuthUser?> restoreSession();

  Future<void> requestPasswordReset({required String email});
}
