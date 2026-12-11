import 'package:equatable/equatable.dart';

import '../../../shared/models/user_role.dart';

enum UserStatus {
  active('active', 'Active'),
  inactive('inactive', 'Inactive');

  const UserStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static UserStatus fromApi(String? value) {
    return value == 'inactive' ? UserStatus.inactive : UserStatus.active;
  }
}

class StaffUser extends Equatable {
  const StaffUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final UserStatus status;

  factory StaffUser.fromJson(Map<String, dynamic> json) {
    return StaffUser(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: UserRole.fromApiValue(json['role'] as String?),
      status: UserStatus.fromApi(
        json['status'] as String? ??
            ((json['is_active'] as bool? ?? true) ? 'active' : 'inactive'),
      ),
    );
  }

  StaffUser copyWith({
    String? id,
    String? fullName,
    String? email,
    UserRole? role,
    UserStatus? status,
  }) {
    return StaffUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [id, fullName, email, role, status];
}

class StaffUserInput {
  const StaffUserInput({
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
    this.password,
  });

  final String fullName;
  final String email;
  final UserRole role;
  final UserStatus status;
  final String? password;

  Map<String, dynamic> toPayload() => {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'role': role.apiValue,
        'status': status.apiValue,
        if (password != null && password!.isNotEmpty) 'password': password,
      };
}
