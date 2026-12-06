import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends GetxController {
  static const _prefsKey = 'is_dark_theme';

  final _isDarkTheme = false.obs;

  bool get isDarkTheme => _isDarkTheme.value;

  ThemeMode get themeMode => _isDarkTheme.value ? ThemeMode.dark : ThemeMode.light;

  @override
  void onInit() {
    super.onInit();
    _loadPersistedTheme();
  }

  Future<void> _loadPersistedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkTheme.value = prefs.getBool(_prefsKey) ?? false;
  }

  Future<void> toggleTheme() async {
    _isDarkTheme.value = !_isDarkTheme.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, _isDarkTheme.value);
  }
}
