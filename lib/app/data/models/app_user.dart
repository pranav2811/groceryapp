import 'delivery_address.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.isAdmin = false,
    this.address,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final bool isAdmin;
  final DeliveryAddress? address;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) => AppUser(
    uid: uid,
    name: (data['name'] ?? '').toString(),
    email: (data['email'] ?? '').toString(),
    phone: (data['phone'] ?? '').toString(),
    isAdmin: data['role'] == 'admin',
    address: DeliveryAddress.tryParse(data['address']),
  );
}
