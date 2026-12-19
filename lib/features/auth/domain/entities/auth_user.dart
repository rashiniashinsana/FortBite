enum UserRole { customer, vendorAdmin }

extension UserRoleLabel on UserRole {
  String get label => this == UserRole.customer ? 'Customer' : 'Cafe Vendor';

  String get apiValue =>
      this == UserRole.customer ? 'customer' : 'vendor_admin';

  static UserRole fromApi(String? value) =>
      value == 'vendor_admin' ? UserRole.vendorAdmin : UserRole.customer;
}

const String guestUserId = 'guest';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.token,
    this.cafeId,
  });

  /// Offline guest session: browses cached data and queues orders locally.
  const AuthUser.guest()
    : id = guestUserId,
      email = '',
      name = 'Guest',
      role = UserRole.customer,
      token = null,
      cafeId = null;

  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? token;
  final int? cafeId;

  bool get isGuest => id == guestUserId;

  bool get isVendor => role == UserRole.vendorAdmin;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.id == id &&
      other.email == email &&
      other.role == role &&
      other.cafeId == cafeId;

  @override
  int get hashCode => Object.hash(id, email, role, cafeId);
}
