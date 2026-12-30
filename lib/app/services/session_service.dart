import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../data/models/app_user.dart';
import '../data/models/delivery_address.dart';
import '../data/repositories/user_repository.dart';
import '../routes/app_routes.dart';
import 'cart_service.dart';
import 'shop_service.dart';

/// The signed-in user, and where they belong in the app.
class SessionService extends GetxService {
  final _auth = FirebaseAuth.instance;
  final _users = Get.find<UserRepository>();

  final user = Rxn<AppUser>();

  User? get firebaseUser => _auth.currentUser;

  /// The future of a navigation call completes when that screen is closed, so
  /// it must not be awaited.
  void _open(String route) => unawaited(Get.offAllNamed<void>(route));

  /// Loads the profile and opens the matching screen. Throws when the profile
  /// cannot be read, so that callers can offer a retry.
  Future<void> openStartScreen() async {
    final account = _auth.currentUser;
    if (account == null) {
      _open(Routes.welcome);
      return;
    }
    user.value = await _users.find(account.uid);
    final profile = user.value;
    Get.find<ShopService>().start();
    _open(
      profile == null
          ? Routes.completeProfile
          : profile.isAdmin
          ? Routes.admin
          : Routes.base,
    );
  }

  Future<void> createProfile({
    required String name,
    required String email,
  }) async {
    final account = _auth.currentUser!;
    await _users.create(
      uid: account.uid,
      name: name,
      email: email,
      phone: _localNumber(account.phoneNumber ?? ''),
    );
    await openStartScreen();
  }

  Future<void> updateProfile({
    required String name,
    required String email,
  }) async {
    final uid = user.value!.uid;
    await _users.updateProfile(uid, name: name, email: email);
    user.value = await _users.find(uid);
  }

  static const maxAddresses = 10;

  /// Adds [address], or replaces the one at [index].
  Future<void> saveAddress(DeliveryAddress address, {int? index}) {
    final addresses = [...user.value!.addresses];
    if (index == null) {
      addresses.add(address);
    } else {
      addresses[index] = address;
    }
    return _saveAddresses(addresses);
  }

  Future<void> deleteAddress(int index) =>
      _saveAddresses([...user.value!.addresses]..removeAt(index));

  Future<void> setDefaultAddress(int index) {
    final addresses = [...user.value!.addresses];
    return _saveAddresses([addresses.removeAt(index), ...addresses]);
  }

  Future<void> _saveAddresses(List<DeliveryAddress> addresses) async {
    final uid = user.value!.uid;
    await _users.saveAddresses(uid, addresses);
    user.value = await _users.find(uid);
  }

  Future<void> signOut() async {
    Get.find<ShopService>().stop();
    await _auth.signOut();
    Get.find<CartService>().clear();
    _open(Routes.login);
    user.value = null;
  }

  static String _localNumber(String phone) =>
      phone.length > 10 ? phone.substring(phone.length - 10) : phone;
}
