import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../components/feedback.dart';
import '../../routes/app_routes.dart';
import '../../services/session_service.dart';

/// Phone sign-in. One flow serves new and returning customers: anyone without
/// a profile is asked for their details after the code is verified.
class AuthController extends GetxController {
  final _auth = FirebaseAuth.instance;
  final _session = Get.find<SessionService>();

  final busy = false.obs;
  final phone = ''.obs;
  String _verificationId = '';
  int? _resendToken;

  Future<void> sendCode(String number, {bool resend = false}) async {
    if (busy.value) return;
    if (number != phone.value) _resendToken = null;
    phone.value = number;
    busy.value = true;
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: '${Constants.countryCode}$number',
        forceResendingToken: _resendToken,
        // Android can read the SMS by itself.
        verificationCompleted: _signIn,
        verificationFailed: (e) {
          busy.value = false;
          showError(_messageFor(e));
        },
        codeSent: (id, token) {
          busy.value = false;
          _verificationId = id;
          _resendToken = token;
          if (resend) {
            showMessage('A new code is on its way');
          } else {
            unawaited(Get.toNamed<void>(Routes.otp));
          }
        },
        codeAutoRetrievalTimeout: (id) => _verificationId = id,
      );
    } catch (e) {
      debugPrint('verifyPhoneNumber failed: $e');
      busy.value = false;
      showError('Could not send the code. Please try again.');
    }
  }

  Future<void> verifyCode(String code) async {
    if (busy.value) return;
    await _signIn(
      PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: code,
      ),
    );
  }

  Future<void> _signIn(PhoneAuthCredential credential) async {
    busy.value = true;
    try {
      await _auth.signInWithCredential(credential);
      await _session.openStartScreen();
    } on FirebaseAuthException catch (e) {
      showError(_messageFor(e));
    } catch (e) {
      debugPrint('Sign-in failed: $e');
      showError('Could not sign you in. Please try again.');
    } finally {
      busy.value = false;
    }
  }

  String _messageFor(FirebaseAuthException e) {
    debugPrint('Auth error ${e.code}: ${e.message}');
    return switch (e.code) {
      'invalid-verification-code' => 'That code is not right. Try again.',
      'session-expired' => 'That code has expired. Request a new one.',
      'invalid-phone-number' => 'That phone number is not valid.',
      // The SMS region policy in the Firebase console blocks the number.
      'operation-not-allowed' => 'We cannot text this number yet.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'network-request-failed' => 'No internet connection.',
      _ => 'Something went wrong. Please try again.',
    };
  }
}
