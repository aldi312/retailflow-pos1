import '../../../core/errors/app_failure.dart';
import '../../../core/network/token_storage.dart';
import '../../../shared/models/user_role.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Isolated prototype/demo authentication repository.
/// Never mixed with production DRF repository logic.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({required TokenStorage tokenStorage})
      : _tokenStorage = tokenStorage;

  final TokenStorage _tokenStorage;

  static const List<AuthUser> demoUsers = [
    AuthUser(
      id: 'usr-owner-1',
      fullName: 'Elena Vance',
      email: 'owner@retailflow.demo',
      role: UserRole.ownerAdmin,
      storeId: 'store-001',
      storeName: 'RetailFlow Flagship Store',
    ),
    AuthUser(
      id: 'usr-cashier-1',
      fullName: 'Marcus Chen',
      email: 'cashier@retailflow.demo',
      role: UserRole.cashier,
      storeId: 'store-001',
      storeName: 'RetailFlow Flagship Store',
    ),
    AuthUser(
      id: 'usr-inv-1',
      fullName: 'Nadia Patel',
      email: 'inventory@retailflow.demo',
      role: UserRole.inventoryStaff,
      storeId: 'store-001',
      storeName: 'RetailFlow Flagship Store',
    ),
  ];

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final normalizedEmail = email.trim().toLowerCase();
    final matchedUser = demoUsers.cast<AuthUser?>().firstWhere(
          (u) => u!.email.toLowerCase() == normalizedEmail,
          orElse: () => null,
        );

    if (matchedUser == null || password.length < 6) {
      throw const UnauthorizedFailure(
        'Invalid demo credentials. Use one of the Demo Mode quick-fill accounts.',
      );
    }

    final access = 'demo-access-${matchedUser.id}';
    final refresh = 'demo-refresh-${matchedUser.id}';
    await _tokenStorage.saveTokens(accessToken: access, refreshToken: refresh);

    return AuthSession(
      user: matchedUser,
      accessToken: access,
      refreshToken: refresh,
    );
  }

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await _tokenStorage.clearTokens();
  }

  @override
  Future<AuthUser?> restoreSession() async {
    final token = await _tokenStorage.getAccessToken();
    if (token == null || !token.startsWith('demo-access-')) return null;
    final userId = token.replaceFirst('demo-access-', '');
    return demoUsers.cast<AuthUser?>().firstWhere(
          (u) => u!.id == userId,
          orElse: () => null,
        );
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
}
