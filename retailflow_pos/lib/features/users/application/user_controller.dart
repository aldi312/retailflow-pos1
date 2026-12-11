import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/staff_user.dart';

class UserController extends AsyncNotifier<List<StaffUser>> {
  @override
  Future<List<StaffUser>> build() {
    ref.watch(activeStoreIdProvider);
    return ref.read(userRepositoryProvider).fetchUsers();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(userRepositoryProvider).fetchUsers(),
    );
  }

  Future<void> createUser(StaffUserInput input) async {
    await ref.read(userRepositoryProvider).createUser(input);
    await refresh();
  }

  Future<void> updateUser(String id, StaffUserInput input) async {
    await ref.read(userRepositoryProvider).updateUser(id, input);
    await refresh();
  }
}

final userControllerProvider =
    AsyncNotifierProvider<UserController, List<StaffUser>>(UserController.new);
