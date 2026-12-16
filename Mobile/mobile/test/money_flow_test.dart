import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// The whole money path by tapping the real buttons, light and dark, for customer and technician.
void main() {
  loadTajawal();

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';

    group('customer money flow [$theme]', () {
      testWidgets('theme really is $theme on the order screen', (tester) async {
        await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        final ctx = tester.element(find.byType(Scaffold).first);
        expect(Theme.of(ctx).brightness, dark ? Brightness.dark : Brightness.light);
      });

      testWidgets('confirm the technician amount (350) sends confirm:r3:350 and closes the order', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        await tester.tap(find.text('أكّد المبلغ'));
        await settle(tester);
        await tester.tap(find.text('تأكيد المبلغ'));
        await settle(tester);
        expect(b.calls, ['confirm:r3:350']);
        expect(find.text('أكّد المبلغ'), findsNothing);
        expect(find.text('الشغلانة اتقفلت'), findsOneWidget);
      });

      testWidgets('a different amount (300) sends confirm:r3:300 and the order goes to admin review', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        await tester.tap(find.text('أكّد المبلغ'));
        await settle(tester);
        await tester.enterText(find.widgetWithText(TextField, 'المبلغ بالجنيه'), '300');
        await tester.tap(find.text('تأكيد المبلغ'));
        await settle(tester);
        expect(b.calls, ['confirm:r3:300']);
        expect(find.text('أكّد المبلغ'), findsNothing);
        expect(screenText(tester), contains('الإدارة'));
      });

      testWidgets('a different amount is a dispute and the rating still opens on its own', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        await tester.tap(find.text('أكّد المبلغ'));
        await settle(tester);
        await tester.enterText(find.widgetWithText(TextField, 'المبلغ بالجنيه'), '300');
        await tester.tap(find.text('تأكيد المبلغ'));
        await settle(tester);
        // The dispute ends the request and the rating opens right away, with no "wait for the admin".
        expect(find.text('إرسال التقييم'), findsOneWidget);
        expect(screenText(tester), isNot(contains('مستني')));
        await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.byType(IconButton)).at(4));
        await tester.pump();
        await tester.tap(find.text('إرسال التقييم'));
        await settle(tester);
        expect(b.calls, ['confirm:r3:300', 'rate:r3:5:']);
        expect(screenText(tester), contains('الإدارة'));
      });

      testWidgets('an empty or non-numeric amount sends nothing', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        await tester.tap(find.text('أكّد المبلغ'));
        await settle(tester);
        for (final bad in ['', 'abc', '-5']) {
          await tester.enterText(find.widgetWithText(TextField, 'المبلغ بالجنيه'), bad);
          await tester.tap(find.text('تأكيد المبلغ'));
          await settle(tester);
        }
        expect(b.calls, isEmpty);
      });

      testWidgets('dispute: "رجوع" sends nothing, "ابعت الاعتراض" sends dispute:r3 and the order shows admin review', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        await tester.tap(find.text('عندي اعتراض على المبلغ'));
        await settle(tester);
        await tester.tap(find.text('رجوع'));
        await settle(tester);
        expect(b.calls, isEmpty);
        await tester.tap(find.text('عندي اعتراض على المبلغ'));
        await settle(tester);
        await tester.tap(find.text('ابعت الاعتراض'));
        await settle(tester);
        expect(b.calls, ['dispute:r3']);
        expect(find.text('عندي اعتراض على المبلغ'), findsNothing);
        expect(find.text('أكّد المبلغ'), findsNothing);
        // An objection without a figure must not read as "I confirmed zero".
        expect(find.text('اعترض'), findsOneWidget);
        expect(find.text('0 جنيه'), findsNothing);
      });

      testWidgets('after confirming, the rating opens on its own and sends review:r3:4', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        // Nothing offers a rating before the confirmation lands.
        expect(find.text('قيّم الفني'), findsNothing);
        await tester.tap(find.text('أكّد المبلغ'));
        await settle(tester);
        await tester.tap(find.text('تأكيد المبلغ'));
        await settle(tester);
        // No extra tap and no extra screen: the rating is already open.
        expect(find.text('إرسال التقييم'), findsOneWidget);
        await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.byType(IconButton)).at(3));
        await tester.pump();
        await tester.enterText(find.widgetWithText(TextField, 'ملاحظاتك (اختياري)'), 'شغل نضيف');
        await tester.tap(find.text('إرسال التقييم'));
        await settle(tester);
        expect(b.calls, ['confirm:r3:350', 'rate:r3:4:شغل نضيف']);
      });

      testWidgets('cancel an assigned order: "رجوع" sends nothing, confirm sends cancel:r1', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await tester.tap(find.text('طلباتي').last);
        await settle(tester);
        await tester.tap(find.text(technicianR1).first);
        await settle(tester);
        await tester.scrollUntilVisible(find.text('إلغاء الطلب'), 300, scrollable: find.byType(Scrollable).first);
        await tester.tap(find.text('إلغاء الطلب'));
        await settle(tester);
        await tester.tap(find.text('رجوع'));
        await settle(tester);
        expect(b.calls, isEmpty);
        await tester.tap(find.text('إلغاء الطلب'));
        await settle(tester);
        await tester.tap(find.text('إلغاء الطلب').last);
        await settle(tester);
        expect(b.calls, ['cancel:r1']);
      });

      testWidgets('the customer still sees prices: visit fee and the collected amount', (tester) async {
        await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        final t = screenText(tester);
        expect(t, contains('350 جنيه'));
        expect(t, contains('100 جنيه'));
      });
    });

    group('technician money flow [$theme]', () {
      testWidgets('starting the work at the customer needs no price and opens the one money sheet', (tester) async {
        final b = await setup(tester, dark: dark);
        await seedStatus(tester, b, 'r1', [RequestStatus.onTheWay, RequestStatus.arrived]);
        await login(tester, 'technician@test.com');
        await technicianOpens(tester, technicianR1);
        await tester.tap(find.text('ابدأ التصليح'));
        await settle(tester);
        expect(find.text('خلّصت، سجّل المبلغ'), findsOneWidget);
        expect(find.text('سجّل سعر التصليح'), findsNothing);
      });

      testWidgets('finish with 400 sends collect:r1:400 and shows the amount he collected', (tester) async {
        final b = await setup(tester, dark: dark);
        await seedStatus(tester, b, 'r1', [RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]);
        await login(tester, 'technician@test.com');
        await technicianOpens(tester, technicianR1);
        await tester.tap(find.text('خلّصت، سجّل المبلغ'));
        await settle(tester);
        await tester.enterText(find.widgetWithText(TextField, 'المبلغ بالجنيه'), '400');
        await tester.tap(find.text('إرسال للعميل'));
        await settle(tester);
        expect(b.calls, ['collect:r1:400']);
        expect(screenText(tester), contains('400 جنيه'));
        expect(find.text('خلّصت، سجّل المبلغ'), findsNothing);
      });

      testWidgets('an empty amount sends nothing from the money sheet', (tester) async {
        final b = await setup(tester, dark: dark);
        await seedStatus(tester, b, 'r1', [RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]);
        await login(tester, 'technician@test.com');
        await technicianOpens(tester, technicianR1);
        await tester.tap(find.text('خلّصت، سجّل المبلغ'));
        await settle(tester);
        await tester.enterText(find.widgetWithText(TextField, 'المبلغ بالجنيه'), '');
        await tester.tap(find.text('إرسال للعميل'));
        await settle(tester);
        expect(b.calls, isEmpty);
      });

      testWidgets('the technician never sees salary, commission or payout wording on any screen', (tester) async {
        final b = await setup(tester, dark: dark);
        await seedStatus(tester, b, 'r1', [RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]);
        await login(tester, 'technician@test.com');
        const banned = ['عمولة', 'راتب', 'مرتب', 'أرباح', 'ارباح', 'صافي', 'نسبة المنصة', 'تحويل', 'payout', 'commission', 'salary'];
        final seen = StringBuffer();
        seen.write(screenText(tester));
        for (final tab in ['جدولي', 'ملخص', 'تقييمات', 'حسابي', 'اليوم']) {
          await tester.tap(find.text(tab).last);
          await settle(tester);
          seen.write(screenText(tester));
        }
        await technicianOpens(tester, technicianR1);
        seen.write(screenText(tester));
        await tester.tap(find.text('خلّصت، سجّل المبلغ'));
        await settle(tester);
        seen.write(screenText(tester));
        for (final w in banned) {
          expect(seen.toString().toLowerCase(), isNot(contains(w.toLowerCase())), reason: 'technician screens must not mention "$w"');
        }
      });
    });

    group('disputed order [$theme]', () {
      Future<RecordingBackend> disputed(WidgetTester tester) => setup(tester, dark: dark, seed: (b) async {
            for (final s in [RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]) {
              await b.updateStatus('r1', s);
            }
            await b.finishJob('r1', 300);
            await b.confirmCollectedAmount('r1', 250);
            b.calls.clear();
          });

      testWidgets('customer sees the order in admin review and has no confirm or dispute buttons', (tester) async {
        final b = await disputed(tester);
        await login(tester, 'customer@test.com');
        await tester.tap(find.text('طلباتي').last);
        await settle(tester);
        await tester.tap(find.text(technicianR1).first);
        await settle(tester);
        expect(find.text('أكّد المبلغ'), findsNothing);
        expect(find.text('عندي اعتراض على المبلغ'), findsNothing);
        final t = screenText(tester);
        expect(t, contains('250 جنيه'));
        expect(t, contains('300 جنيه'));
        expect(b.calls, isEmpty);
      });

      testWidgets('technician sees the review note, his own recorded amount, and no action buttons', (tester) async {
        await disputed(tester);
        await login(tester, 'technician@test.com');
        await technicianOpens(tester, technicianR1);
        final t = screenText(tester);
        expect(t, contains('مبلغ الشغلانة في مراجعة الإدارة'));
        expect(t, contains('300 جنيه'));
        expect(t, isNot(contains('250')), reason: 'the technician does not see the customer figure');
        for (final l in ['خلّصت، سجّل المبلغ', 'ابدأ التصليح', 'أنا في الطريق', 'وصلت عند العميل']) {
          expect(find.widgetWithText(FilledButton, l), findsNothing, reason: l);
        }
      });

      testWidgets('a disputed order is not offered as the technician\'s next job', (tester) async {
        await disputed(tester);
        await login(tester, 'technician@test.com');
        expect(find.text('الشغلانة الجاية'), findsOneWidget);
        expect(find.text('مستني فلوس أو مراجعة'), findsOneWidget);
      });
    });
  }
}
