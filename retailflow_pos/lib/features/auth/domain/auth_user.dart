import 'package:equatable/equatable.dart';

import '../../../shared/models/user_role.dart';
import 'store_membership.dart';

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.storeId,
    required this.storeName,
    this.memberships = const [],
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String storeId;
  final String storeName;
  final List<StoreMembership> memberships;

  factory AuthUser.fromJson(
    Map<String, dynamic> json, {
    String? selectedStoreId,
  }) {
    final memberships = (json['memberships'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(StoreMembership.fromJson)
        .toList(growable: false);
    final membership = memberships.cast<StoreMembership?>().firstWhere(
          (item) => item?.storeId == selectedStoreId,
          orElse: () => memberships.isEmpty ? null : memberships.first,
        );
    return AuthUser(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: UserRole.fromApiValue(
        (json['role'] ?? membership?.role.apiValue) as String?,
      ),
      storeId: (json['store_id'] ?? membership?.storeId ?? '').toString(),
      storeName: (json['store_name'] ?? membership?.storeName ?? '').toString(),
      memberships: memberships,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'role': role.apiValue,
        'store_id': storeId,
        'store_name': storeName,
        'memberships': memberships
            .map((membership) => {
                  'store_id': membership.storeId,
                  'store_name': membership.storeName,
                  'role': membership.role.apiValue,
                })
            .toList(),
      };

  AuthUser selectStore(StoreMembership membership) => AuthUser(
        id: id,
        fullName: fullName,
        email: email,
        role: membership.role,
        storeId: membership.storeId,
        storeName: membership.storeName,
        memberships: memberships,
      );

  @override
  List<Object?> get props => [
        id,
        fullName,
        email,
        role,
        storeId,
        storeName,
        memberships,
      ];
}

class AuthSession extends Equatable {
  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final AuthUser user;
  final String accessToken;
  final String refreshToken;

  @override
  List<Object?> get props => [user, accessToken, refreshToken];
}
