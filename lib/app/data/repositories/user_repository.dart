import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/delivery_address.dart';

class UserRepository {
  final _users = FirebaseFirestore.instance.collection('users');

  /// Returns null when the account has no profile yet.
  Future<AppUser?> find(String uid) async {
    final data = (await _users.doc(uid).get()).data();
    return data == null ? null : AppUser.fromMap(uid, data);
  }

  Future<void> create({
    required String uid,
    required String name,
    required String email,
    required String phone,
  }) => _users.doc(uid).set({
    'name': name,
    'email': email,
    'phone': phone,
    'role': 'customer',
    'createdAt': FieldValue.serverTimestamp(),
  });

  Future<void> updateProfile(
    String uid, {
    required String name,
    required String email,
  }) => _users.doc(uid).update({'name': name, 'email': email});

  Future<void> saveAddresses(String uid, List<DeliveryAddress> addresses) =>
      _users.doc(uid).update({
        'addresses': [for (final address in addresses) address.toMap()],
      });
}
