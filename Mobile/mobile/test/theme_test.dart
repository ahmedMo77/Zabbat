import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/app/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/harness.dart';

/// The light/dark switch: light is the default, the platform preference never decides,
/// the choice is stored, and both sides of the app can reach the switch.
void main() {
  loadTajawal();

  group('theme controller', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('starts light when nothing is stored', () async {
      final c = ThemeController();
      await c.load();
      expect(c.isDark, isFalse);
    });

    test('loads a stored dark choice', () async {
      SharedPreferences.setMockInitialValues({ThemeController.storageKey: 'dark'});
      final c = ThemeController();
      await c.load();
      expect(c.isDark, isTrue);
    });

    test('setDark stores the choice and toggle flips it back', () async {
      final c = ThemeController();
      await c.setDark(true);
      expect((await SharedPreferences.getInstance()).getString(ThemeController.storageKey), 'dark');
      await c.toggle();
      expect(c.isDark, isFalse);
      expect((await SharedPreferences.getInstance()).getString(ThemeController.storageKey), 'light');
    });
  });

  group('theme switch in the app', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('a phone in dark mode still opens light', (tester) async {
      await setup(tester, dark: true, themeMode: ThemeMode.light);
      await login(tester, 'customer@test.com');
      final ctx = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(ctx).brightness, Brightness.light);
    });

    testWidgets('customer flips the switch in حسابي: the app turns dark and the choice is stored', (tester) async {
      await setup(tester, dark: true, themeMode: ThemeMode.light);
      await login(tester, 'customer@test.com');
      await tester.tap(find.text('حسابي').last);
      await settle(tester);
      expect(find.text('المظهر'), findsOneWidget);
      final toggle = find.descendant(of: find.byType(ThemeSwitchTile), matching: find.byType(Switch));
      expect(toggle, findsOneWidget);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await settle(tester);
      final ctx = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(ctx).brightness, Brightness.dark);
      await tester.runAsync(() async {
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(ThemeController.storageKey), 'dark');
      });
    });

    testWidgets('technician flips the switch in حسابي too', (tester) async {
      await setup(tester, dark: false, themeMode: ThemeMode.light);
      await login(tester, 'technician@test.com');
      await tester.tap(find.text('حسابي').last);
      await settle(tester);
      final toggle = find.descendant(of: find.byType(ThemeSwitchTile), matching: find.byType(Switch));
      expect(toggle, findsOneWidget);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await settle(tester);
      final ctx = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(ctx).brightness, Brightness.dark);
    });
  });
}
