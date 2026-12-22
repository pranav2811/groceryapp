import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../data/models/app_user.dart';
import '../data/models/delivery_address.dart';
import '../data/repositories/user_repository.dart';
import '../routes/app_routes.dart';
import 'cart_service.dart';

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

  Future<void> saveAddress(DeliveryAddress address) async {
    final uid = user.value!.uid;
    await _users.saveAddress(uid, address);
    user.value = await _users.find(uid);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    Get.find<CartService>().clear();
    _open(Routes.login);
    user.value = null;
  }

  static String _localNumber(String phone) =>
      phone.length > 10 ? phone.substring(phone.length - 10) : phone;
}
