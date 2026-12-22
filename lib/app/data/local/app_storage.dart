import 'package:shared_preferences/shared_preferences.dart';

/// Small key-value store for on-device state.
class AppStorage {
  AppStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _darkModeKey = 'dark_mode';
  static const _cartKey = 'cart';

  bool get isDarkMode => _prefs.getBool(_darkModeKey) ?? false;
  Future<void> setDarkMode(bool value) => _prefs.setBool(_darkModeKey, value);

  String? get cart => _prefs.getString(_cartKey);
  Future<void> setCart(String value) => _prefs.setString(_cartKey, value);
}
