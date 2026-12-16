import 'dart:io';

import 'support/fonts.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/app/app.dart';
import 'package:mobile_app/app/di.dart';

Future<void> _toLogin(WidgetTester tester) async {
  await setupDi(useMock: true);
  await tester.pumpWidget(const HomeFixApp());
  await tester.pump(const Duration(seconds: 2)); // splash
  await tester.pumpAndSettle();
  expect(find.text('تخطي'), findsOneWidget);
  await tester.tap(find.text('تخطي'));
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester, String user, String pass) async {
  await tester.enterText(find.byType(TextField).at(0), user);
  await tester.enterText(find.byType(TextField).at(1), pass);
  await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
  await tester.pumpAndSettle(const Duration(seconds: 2));
}

void main() {
  setUpAll(() async {
    // The real Tajawal font in the test so the measurements match the device.
    final loader = FontLoader('packages/ui_kit/Tajawal');
    for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
      final bytes = File(uiKitFontPath('Tajawal-$w.ttf')).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });

  testWidgets('customer: splash, onboarding, login, home, trade tiles, request details', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _toLogin(tester);
    await _login(tester, 'customer@test.com', '123456');
    expect(find.text('عايز تظبّط إيه النهارده؟'), findsOneWidget);
    expect(find.text('طلبك الجاري'), findsOneWidget);
    expect(find.text('تكييف'), findsWidgets); // المهن من قائمة الأدمن
    await tester.tap(find.text('طلباتي').last);
    await tester.pumpAndSettle();
    expect(find.text('الجارية'), findsOneWidget);
    await tester.tap(find.text('إشعارات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    expect(find.text('عناويني'), findsOneWidget);
    await tester.tap(find.text('الرئيسية').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تابع'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('سعر الزيارة والفحص'), findsOneWidget);
  });

  testWidgets('technician: login lands on today tab with availability switch', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _toLogin(tester);
    await _login(tester, 'technician@test.com', '123456');
    expect(find.text('متاح لاستلام شغل'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text('مش متاح دلوقتي'), findsOneWidget);
    for (final tab in ['جدولي', 'ملخص', 'تقييمات', 'حسابي']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('suspended technician sees a clear message', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _toLogin(tester);
    await _login(tester, 'suspended@test.com', '123456');
    expect(find.text('حسابك موقوف. كلّم الإدارة.'), findsOneWidget);
  });
}
