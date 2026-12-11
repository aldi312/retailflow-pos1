import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../domain/staff_user.dart';
import '../domain/user_repository.dart';
import '../../../shared/models/user_role.dart';
import '../../../core/errors/app_failure.dart';

class DrfUserRepository implements UserRepository {
  DrfUserRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<List<StaffUser>> fetchUsers() {
    return _apiClient.getPaginated<StaffUser>(
      ApiEndpoints.users,
      parser: StaffUser.fromJson,
    );
  }

  @override
  Future<StaffUser> createUser(StaffUserInput input) {
    if (input.role == UserRole.ownerAdmin) {
      throw const ValidationFailure(
        'The Django users API only allows creating CASHIER or INVENTORY_STAFF memberships.',
      );
    }
    return _apiClient.post<StaffUser>(
      ApiEndpoints.users,
      data: {
        'full_name': input.fullName.trim(),
        'email': input.email.trim(),
        'role': input.role == UserRole.inventoryStaff
            ? 'INVENTORY_STAFF'
            : 'CASHIER',
        'status': input.status.apiValue,
        'password': input.password,
      },
      parser: (data) => StaffUser.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<StaffUser> updateUser(String id, StaffUserInput input) {
    if (input.password != null && input.password!.isNotEmpty) {
      throw const ValidationFailure(
        'Password changes are not supported by the current Django users API.',
      );
    }
    return _apiClient.patch<StaffUser>(
      ApiEndpoints.userById(id),
      data: {
        'full_name': input.fullName.trim(),
        'email': input.email.trim(),
        'role': input.role == UserRole.ownerAdmin
            ? 'OWNER'
            : input.role == UserRole.inventoryStaff
                ? 'INVENTORY_STAFF'
                : 'CASHIER',
        'status': input.status.apiValue,
      },
      parser: (data) => StaffUser.fromJson(data as Map<String, dynamic>),
    );
  }
}
