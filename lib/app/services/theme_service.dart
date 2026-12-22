import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/local/app_storage.dart';

class ThemeService extends GetxService {
  final _storage = Get.find<AppStorage>();
  late final isDark = _storage.isDarkMode.obs;

  ThemeMode get mode => isDark.value ? ThemeMode.dark : ThemeMode.light;

  void setDark(bool value) {
    isDark.value = value;
    _storage.setDarkMode(value);
    Get.changeThemeMode(mode);
  }
}
