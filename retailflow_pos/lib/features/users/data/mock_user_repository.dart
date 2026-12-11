import '../../../core/errors/app_failure.dart';
import '../../../shared/models/user_role.dart';
import '../domain/staff_user.dart';
import '../domain/user_repository.dart';

class MockUserRepository implements UserRepository {
  final List<StaffUser> _users = [
    const StaffUser(
      id: 'usr-owner-1',
      fullName: 'Elena Vance',
      email: 'owner@retailflow.demo',
      role: UserRole.ownerAdmin,
      status: UserStatus.active,
    ),
    const StaffUser(
      id: 'usr-cashier-1',
      fullName: 'Marcus Chen',
      email: 'cashier@retailflow.demo',
      role: UserRole.cashier,
      status: UserStatus.active,
    ),
    const StaffUser(
      id: 'usr-inv-1',
      fullName: 'Nadia Patel',
      email: 'inventory@retailflow.demo',
      role: UserRole.inventoryStaff,
      status: UserStatus.active,
    ),
    const StaffUser(
      id: 'usr-cashier-2',
      fullName: 'Jordan Reyes',
      email: 'jordan.r@retailflow.demo',
      role: UserRole.cashier,
      status: UserStatus.inactive,
    ),
  ];

  @override
  Future<List<StaffUser>> fetchUsers() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return List.unmodifiable(_users);
  }

  @override
  Future<StaffUser> createUser(StaffUserInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final created = StaffUser(
      id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      fullName: input.fullName.trim(),
      email: input.email.trim(),
      role: input.role,
      status: input.status,
    );
    _users.add(created);
    return created;
  }

  @override
  Future<StaffUser> updateUser(String id, StaffUserInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final idx = _users.indexWhere((u) => u.id == id);
    if (idx == -1) throw const NotFoundFailure('User not found.');
    final updated = _users[idx].copyWith(
      fullName: input.fullName.trim(),
      email: input.email.trim(),
      role: input.role,
      status: input.status,
    );
    _users[idx] = updated;
    return updated;
  }
}
