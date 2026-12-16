import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's light/dark choice.
///
/// Light is the default and the platform preference never decides on its own: a phone or browser in
/// dark mode still gets the light theme until the person flips the switch. The choice is stored, so
/// it survives a reload, and storage failures are ignored so a locked-down browser cannot break the app.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController() : super(ThemeMode.light);

  static const storageKey = 'zabbat.theme';

  bool get isDark => value == ThemeMode.dark;

  /// Reads the stored choice. Called once at startup, before the first frame.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      value = prefs.getString(storageKey) == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      value = ThemeMode.light;
    }
  }

  Future<void> setDark(bool dark) async {
    value = dark ? ThemeMode.dark : ThemeMode.light;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, dark ? 'dark' : 'light');
    } catch (_) {
      // The switch still works for this session even when nothing can be stored.
    }
  }

  Future<void> toggle() => setDark(!isDark);
}
