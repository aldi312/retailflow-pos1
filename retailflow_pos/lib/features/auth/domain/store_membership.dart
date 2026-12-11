import 'package:equatable/equatable.dart';

import '../../../shared/models/user_role.dart';

class StoreMembership extends Equatable {
  const StoreMembership({
    required this.storeId,
    required this.storeName,
    required this.role,
  });

  final String storeId;
  final String storeName;
  final UserRole role;

  factory StoreMembership.fromJson(Map<String, dynamic> json) {
    return StoreMembership(
      storeId: (json['store_id'] ?? '').toString(),
      storeName: (json['store_name'] ?? '').toString(),
      role: UserRole.fromApiValue(json['role'] as String?),
    );
  }

  @override
  List<Object?> get props => [storeId, storeName, role];
}
