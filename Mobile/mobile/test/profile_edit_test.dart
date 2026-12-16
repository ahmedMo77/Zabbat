import 'dart:io';

import 'support/fonts.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/app/app.dart';
import 'package:mobile_app/app/di.dart';
import 'package:ui_kit/ui_kit.dart';

Future<void> _toLogin(WidgetTester tester) async {
  await setupDi(useMock: true);
  await tester.pumpWidget(const HomeFixApp());
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تخطي'));
  await tester.pumpAndSettle();
}

Future<void> _loginCustomer(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'customer@test.com');
  await tester.enterText(find.byType(TextField).at(1), '123456');
  await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
  await tester.pumpAndSettle(const Duration(seconds: 2));
}

/// Opens the "account" tab and then "my details".
Future<void> _openProfile(WidgetTester tester) async {
  await tester.tap(find.text('حسابي'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('بياناتي'));
  await tester.pumpAndSettle(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('packages/ui_kit/Tajawal');
    for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
      final bytes = File(uiKitFontPath('Tajawal-$w.ttf')).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });

  testWidgets('العميل بيعدّل اسمه وعنوانه ويشوفهم في حسابي', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    await _loginCustomer(tester);
    await _openProfile(tester);

    expect(find.text('بياناتي'), findsWidgets);
    expect(find.text('الاسم والعنوان'), findsOneWidget);
    expect(find.text('01000000001'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'أحمد عبد الفتاح');
    await tester.enterText(find.byType(TextField).at(1), 'شارع الجيش، المنصورة');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ التعديلات'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('تم حفظ بياناتك'), findsOneWidget);

    // The new name has to show up in the account tab too.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('أحمد عبد الفتاح'), findsWidgets);
  });

  testWidgets('أرقام التواصل بقت صفحة لوحدها من بياناتي', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    await _loginCustomer(tester);
    await _openProfile(tester);

    // The default number shows in the contact-numbers row.
    expect(find.text('01000000001'), findsOneWidget);

    await tester.tap(find.text('تغيير').first);
    await tester.pumpAndSettle();
    expect(find.text('أرقام التواصل'), findsWidgets);
    expect(find.text('01000000001'), findsOneWidget);
    expect(find.text('افتراضي'), findsOneWidget);
  });

  testWidgets('تغيير إيميل مستخدم في حساب تاني بيرجع رسالة واضحة', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    await _loginCustomer(tester);
    await _openProfile(tester);

    final emailRow = find.ancestor(of: find.text('الإيميل'), matching: find.byType(ZCard));
    await tester.tap(find.descendant(of: emailRow, matching: find.text('تغيير')));
    await tester.pumpAndSettle();
    expect(find.text('تغيير الإيميل'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'technician@test.com');
    await tester.tap(find.text('ابعت الكود'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('الإيميل ده مستخدم في حساب تاني.'), findsOneWidget);
  });
}
