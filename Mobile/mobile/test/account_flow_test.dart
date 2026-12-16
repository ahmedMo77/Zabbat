import 'dart:io';

import 'support/fonts.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/app/app.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:mobile_app/app/di.dart';
import 'package:ui_kit/ui_kit.dart';

/// New-account flow: sign up and sign in with email and password only, contact numbers,
/// the contact number at order time, and password reset.
Future<void> _toLogin(WidgetTester tester) async {
  await setupDi(useMock: true);
  await tester.pumpWidget(const HomeFixApp());
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تخطي'));
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester, String email, String pass) async {
  await tester.enterText(find.byType(TextField).at(0), email);
  await tester.enterText(find.byType(TextField).at(1), pass);
  await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
  await tester.pumpAndSettle(const Duration(seconds: 2));
}

Future<void> _pumpFor(WidgetTester tester, int seconds) async {
  for (var i = 0; i < seconds * 2; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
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

  testWidgets('sign-up sends a code, confirming it signs the customer in', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    expect(find.text('الإيميل'), findsOneWidget);
    expect(find.text('رقم الموبايل'), findsNothing);

    await tester.tap(find.text('عميل جديد؟ سجّل حساب'));
    await tester.pumpAndSettle();
    expect(find.text('حساب عميل جديد'), findsOneWidget);
    expect(find.text('الرقم القومي (ID)'), findsNothing);

    // No data: a clear Arabic message.
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب الاسم'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'أحمد عبد الفتاح');
    await tester.enterText(find.byType(TextField).at(1), 'new.customer@test.com');
    await tester.enterText(find.byType(TextField).at(2), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل'));
    // The code screen runs a resend countdown, so pump explicit frames instead of settling.
    await _pumpFor(tester, 2);

    // The code screen, showing the address the code went to, and no session yet.
    expect(find.text('أكد إيميلك'), findsOneWidget);
    expect(find.textContaining('new.customer@test.com'), findsWidgets);

    // Wrong code: the same clear message the forgot-password screen shows.
    await tester.enterText(find.byType(TextField).first, '9999');
    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد'));
    await _pumpFor(tester, 1);
    expect(find.text('الكود غلط أو انتهت صلاحيته.'), findsOneWidget);

    // The right code lands on the home screen, exactly like a login.
    await tester.enterText(find.byType(TextField).first, '1234');
    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد'));
    await _pumpFor(tester, 2);
    expect(find.text('عايز تظبّط إيه النهارده؟'), findsOneWidget);

    // Signed out and back in with the same email and password.
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تسجيل خروج'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await _login(tester, 'new.customer@test.com', '123456');
    expect(find.text('عايز تظبّط إيه النهارده؟'), findsOneWidget);
  });


  test('confirming an account that is already confirmed points the customer at login', () async {
    await setupDi(useMock: true);
    final repo = sl<AuthRepository>();
    final first = await repo.register(
      const RegisterData(name: 'عميل مكرر', email: 'dup@test.com', password: '123456'),
    );
    expect(first.when(ok: (o) => o.needsVerification, err: (_) => false), true);
    final ok = await repo.confirmRegistration(email: 'dup@test.com', code: '1234');
    expect(ok.when(ok: (u) => u.email, err: (f) => f.message), 'dup@test.com');

    final again = await repo.confirmRegistration(email: 'dup@test.com', code: '1234');
    expect(again.when(ok: (_) => '', err: (f) => f.code), 'email_already_confirmed');
  });

  testWidgets('an unconfirmed account that tries to log in lands on the code screen', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    // A sign-up that never confirmed its code. The mock has a small delay, so advance the
    // fake clock while it runs instead of awaiting it on its own.
    final pending = sl<AuthRepository>().register(
      const RegisterData(name: 'عميل معلّق', email: 'pending@test.com', password: '123456'),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await pending;

    await tester.enterText(find.byType(TextField).at(0), 'pending@test.com');
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await _pumpFor(tester, 2);
    expect(find.text('أكد إيميلك'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '1234');
    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد'));
    await _pumpFor(tester, 2);
    expect(find.text('عايز تظبّط إيه النهارده؟'), findsOneWidget);
  });

  testWidgets('الدخول برقم الموبايل مرفوض، والإيميل هو اللي بيدخل', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    await _login(tester, '01000000001', '123456');
    expect(find.text('الإيميل مش صحيح'), findsOneWidget);

    await _login(tester, 'customer@test.com', '123456');
    expect(find.text('عايز تظبّط إيه النهارده؟'), findsOneWidget);
  });

  testWidgets('أرقام التواصل: إضافة، تعيين الافتراضي، ومسح', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    await _login(tester, 'customer@test.com', '123456');

    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أرقام التواصل'));
    await tester.pumpAndSettle();

    // The saved numbers plus the default.
    expect(find.text('01000000001'), findsOneWidget);
    expect(find.text('01099887766'), findsOneWidget);
    expect(find.text('افتراضي'), findsOneWidget);

    // A new number.
    await tester.tap(find.text('رقم جديد'));
    await tester.pumpAndSettle();
    expect(find.text('رقم جديد'), findsWidgets);
    await tester.enterText(find.byType(TextField).at(0), '01055556666');
    await tester.enterText(find.byType(TextField).at(1), 'الشغل');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('01055556666'), findsOneWidget);

    // Make it the default: it has to move to the top of the list.
    await tester.tap(find.byTooltip('خليه الافتراضي').last);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    final yNew = tester.getTopLeft(find.text('01055556666')).dy;
    final yOld = tester.getTopLeft(find.text('01000000001')).dy;
    expect(yNew, lessThan(yOld), reason: 'الرقم الافتراضي بيتعرض الأول');

    // And delete it from the same card.
    final card = find.ancestor(of: find.text('01055556666'), matching: find.byType(ZCard));
    await tester.tap(find.descendant(of: card, matching: find.byIcon(Icons.more_vert_rounded)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسح'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('امسح'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('01055556666'), findsNothing);
    // Deleting the default hands the default to another number instead of leaving none.
    expect(find.text('افتراضي'), findsOneWidget);
  });

  testWidgets('طلب الخدمة بيسأل على رقم التواصل، والرقم الجديد بيتحفظ', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    await _login(tester, 'customer@test.com', '123456');

    await tester.tap(find.text('اوصف مشكلتك واطلب فني'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('الفني يكلمك على أنهي رقم؟'), findsOneWidget);
    // The default is set and ready.
    expect(find.text('الموبايل · 01000000001'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'اللمبة في الأوضة مش بتنور');
    await tester.tap(find.text('رقم تاني'));
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    final phoneField = find.widgetWithText(TextField, 'رقم التواصل');
    final send = find.widgetWithText(FilledButton, 'إرسال الطلب');

    // Incomplete number: a clear message, nothing is sent.
    await tester.scrollUntilVisible(phoneField, 150, scrollable: scrollable);
    await tester.enterText(phoneField, '0101234');
    await tester.scrollUntilVisible(send, 150, scrollable: scrollable);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('رقم الموبايل لازم 11 رقم ويبدأ بـ 01'), findsOneWidget);

    await tester.scrollUntilVisible(phoneField, 150, scrollable: scrollable);
    await tester.enterText(phoneField, '01055557777');
    await tester.scrollUntilVisible(send, 150, scrollable: scrollable);
    await tester.tap(send);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('وصلنا طلبك'), findsOneWidget);
    expect(find.textContaining('01055557777'), findsWidgets);
  });

  testWidgets('استعادة الباسورد بالإيميل من شاشة الدخول', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    await tester.tap(find.text('نسيت الباسورد؟'));
    await tester.pumpAndSettle();
    expect(find.text('هنبعتلك كود على إيميلك'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'customer@test.com');
    await tester.tap(find.widgetWithText(FilledButton, 'ابعت الكود'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('هيوصلك كود'), findsOneWidget);

    // Wrong code.
    await tester.enterText(find.byType(TextField).at(1), '9999');
    await tester.enterText(find.byType(TextField).at(2), '654321');
    await tester.enterText(find.byType(TextField).at(3), '654321');
    await tester.tap(find.widgetWithText(FilledButton, 'تغيير الباسورد'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('الكود غلط أو انتهت صلاحيته.'), findsOneWidget);

    // Correct code plus a new password.
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.tap(find.widgetWithText(FilledButton, 'تغيير الباسورد'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('تم تغيير الباسورد'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'رجوع للدخول'));
    await tester.pumpAndSettle();
    await _login(tester, 'customer@test.com', '654321');
    expect(find.text('عايز تظبّط إيه النهارده؟'), findsOneWidget);
  });

  testWidgets('تغيير الباسورد من بياناتي، والدخول بالباسورد الجديد', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await _toLogin(tester);
    await _login(tester, 'customer@test.com', '123456');
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بياناتي'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    await tester.scrollUntilVisible(find.text('الباسورد'), 150, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('الباسورد'));
    await tester.pumpAndSettle();
    expect(find.text('خلي باسوردك حاجة تعرفها لوحدك'), findsOneWidget);

    // Wrong current password.
    await tester.enterText(find.byType(TextField).at(0), 'wrongpass');
    await tester.enterText(find.byType(TextField).at(1), '777888');
    await tester.enterText(find.byType(TextField).at(2), '777888');
    await tester.tap(find.widgetWithText(FilledButton, 'تغيير الباسورد'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('الباسورد الحالي غلط.'), findsOneWidget);

    // The happy path.
    await tester.enterText(find.byType(TextField).at(0), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'تغيير الباسورد'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('تم تغيير الباسورد'), findsOneWidget);

    // Back, sign out, sign in with the new password.
    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تسجيل خروج'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await _login(tester, 'customer@test.com', '777888');
    expect(find.text('عايز تظبّط إيه النهارده؟'), findsOneWidget);
  });

  testWidgets('login with an empty field stays on the screen, names the field and focuses it', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _toLogin(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب الإيميل'), findsOneWidget);
    expect(find.text('أهلاً بيك'), findsOneWidget, reason: 'no request went out, so the screen did not move');
    expect(tester.widget<TextField>(find.byType(TextField).at(0)).focusNode?.hasFocus, isTrue, reason: 'focus goes to the empty email');

    // Spaces around the email are trimmed before the check; the password is still empty.
    await tester.enterText(find.byType(TextField).at(0), '  customer@test.com  ');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب الباسورد'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).focusNode?.hasFocus, isTrue, reason: 'focus goes to the empty password');
  });

  testWidgets('registration names the first empty field and focuses it', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _toLogin(tester);
    await tester.tap(find.text('عميل جديد؟ سجّل حساب'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب الاسم'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField).at(0)).focusNode?.hasFocus, isTrue);

    await tester.enterText(find.byType(TextField).at(0), 'أحمد عبد الفتاح');
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب الإيميل'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).focusNode?.hasFocus, isTrue);
  });
}
