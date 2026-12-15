enum UserRole { customer, vendorAdmin }

extension UserRoleX on UserRole {
  String get label =>
      this == UserRole.customer ? 'Customer' : 'Vendor / Cafe Owner';

  String get apiValue =>
      this == UserRole.customer ? 'customer' : 'vendor_admin';

  static UserRole fromApi(String? raw) {
    return raw == 'vendor_admin' ? UserRole.vendorAdmin : UserRole.customer;
  }
}

class UserEntity {
  const UserEntity({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.token,
    this.isGuest = false,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? token;
  final bool isGuest;

  UserEntity copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    String? token,
    bool? isGuest,
  }) {
    return UserEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      token: token ?? this.token,
      isGuest: isGuest ?? this.isGuest,
    );
  }
}
