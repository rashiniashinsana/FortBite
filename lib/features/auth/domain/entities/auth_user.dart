enum UserRole { customer, vendorAdmin }

extension UserRoleLabel on UserRole {
  String get label => this == UserRole.customer ? 'Customer' : 'Vendor/Admin';

  String get apiValue =>
      this == UserRole.customer ? 'customer' : 'vendor_admin';
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.token,
  });

  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? token;

  AuthUser copyWith({
    String? id,
    String? email,
    String? name,
    UserRole? role,
    String? token,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      token: token ?? this.token,
    );
  }
}
