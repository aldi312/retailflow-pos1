import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/token_storage.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

class DrfAuthRepository implements AuthRepository {
  DrfAuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final session = await _apiClient.post<AuthSession>(
      ApiEndpoints.authLogin,
      data: {'email': email.trim(), 'password': password},
      parser: (data) {
        final map = data as Map<String, dynamic>;
        final access = (map['access'] ?? map['access_token'] ?? '').toString();
        final refresh =
            (map['refresh'] ?? map['refresh_token'] ?? '').toString();
        final userMap = map['user'] as Map<String, dynamic>;
        return AuthSession(
          user: AuthUser.fromJson(userMap),
          accessToken: access,
          refreshToken: refresh,
        );
      },
    );

    if (session.user.memberships.isEmpty || session.user.storeId.isEmpty) {
      throw const ForbiddenFailure(
        'This account has no active store membership. Ask a store owner to grant access.',
      );
    }

    await _tokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await _tokenStorage.saveStoreId(session.user.storeId);
    return session;
  }

  @override
  Future<void> logout() async {
    // The backend has no logout/blacklist endpoint. Clear the local session.
    await _tokenStorage.clearTokens();
  }

  @override
  Future<AuthUser?> restoreSession() async {
    final token = await _tokenStorage.getAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      final selectedStoreId = await _tokenStorage.getStoreId();
      final user = await _apiClient.get<AuthUser>(
        ApiEndpoints.authMe,
        parser: (data) => AuthUser.fromJson(
          data as Map<String, dynamic>,
          selectedStoreId: selectedStoreId,
        ),
      );
      if (user.memberships.isEmpty || user.storeId.isEmpty) {
        await _tokenStorage.clearTokens();
        return null;
      }
      await _tokenStorage.saveStoreId(user.storeId);
      return user;
    } catch (_) {
      await _tokenStorage.clearTokens();
      return null;
    }
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    throw const NotFoundFailure(
      'Password reset is not available: the Django API has no password reset endpoint yet.',
    );
  }
}
