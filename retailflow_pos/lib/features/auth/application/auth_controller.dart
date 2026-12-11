import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/store_membership.dart';
import '../domain/auth_user.dart';

class AuthState extends Equatable {
  const AuthState({
    this.user,
    this.isInitializing = true,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final AuthUser? user;
  final bool isInitializing;
  final bool isSubmitting;
  final String? errorMessage;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AuthUser? user,
    bool clearUser = false,
    bool? isInitializing,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isInitializing: isInitializing ?? this.isInitializing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [user, isInitializing, isSubmitting, errorMessage];
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restoreSession);
    return const AuthState(isInitializing: true);
  }

  Future<void> _restoreSession() async {
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.restoreSession();
      state = AuthState(user: user, isInitializing: false);
    } catch (_) {
      state = const AuthState(isInitializing: false);
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final session = await repo.login(email: email, password: password);
      await ref.read(tokenStorageProvider).saveStoreId(session.user.storeId);
      state = AuthState(
        user: session.user,
        isInitializing: false,
        isSubmitting: false,
      );
      return true;
    } catch (error) {
      final failure = ErrorMapper.mapException(error);
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: failure.message,
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await ref.read(authRepositoryProvider).logout();
    } finally {
      state = const AuthState(isInitializing: false, isSubmitting: false);
    }
  }

  Future<void> selectStore(StoreMembership membership) async {
    final user = state.user;
    if (user == null ||
        !user.memberships.any((item) => item.storeId == membership.storeId)) {
      return;
    }
    await ref.read(tokenStorageProvider).saveStoreId(membership.storeId);
    state = state.copyWith(user: user.selectStore(membership));
  }

  void handleSessionExpired() {
    state = const AuthState(
      isInitializing: false,
      isSubmitting: false,
      errorMessage: 'Session expired. Please sign in again.',
    );
  }

  Future<String?> requestPasswordReset(String email) async {
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email: email);
      return null;
    } catch (error) {
      return ErrorMapper.mapException(error).message;
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
