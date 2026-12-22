import 'delivery_address.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.isAdmin = false,
    this.addresses = const [],
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final bool isAdmin;

  /// Saved addresses, the default one first.
  final List<DeliveryAddress> addresses;

  DeliveryAddress? get address => addresses.isEmpty ? null : addresses.first;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) => AppUser(
    uid: uid,
    name: (data['name'] ?? '').toString(),
    email: (data['email'] ?? '').toString(),
    phone: (data['phone'] ?? '').toString(),
    isAdmin: data['role'] == 'admin',
    addresses: _parseAddresses(data),
  );

  /// Older profiles hold a single `address` instead of a list.
  static List<DeliveryAddress> _parseAddresses(Map<String, dynamic> data) {
    final list = data['addresses'];
    return [
      for (final raw in list is List ? list : [data['address']])
        if (DeliveryAddress.tryParse(raw) case final address?) address,
    ];
  }
}
