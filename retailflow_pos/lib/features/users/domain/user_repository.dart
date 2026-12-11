import 'staff_user.dart';

abstract class UserRepository {
  Future<List<StaffUser>> fetchUsers();
  Future<StaffUser> createUser(StaffUserInput input);
  Future<StaffUser> updateUser(String id, StaffUserInput input);
}
